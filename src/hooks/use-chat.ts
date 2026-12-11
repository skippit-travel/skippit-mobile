import { useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { Client, type IMessage } from '@stomp/stompjs';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { currentSession, getAccessToken, refreshRejectedToken } from '@/auth/auth-store';
import { refreshConversations } from '@/hooks/use-conversations-page';
import { config } from '@/utils/config';
import type { MessageDef, UserTeaserDef } from '@/utils/shapes/conversation-def';
import type * as Api from '@/utils/shapes/api-types';

export type ChatMessage = MessageDef & { pending?: boolean; sentAfter?: string };
type ChatState = { messages: ChatMessage[]; loaded: boolean; hasMore: boolean; newestFailed: boolean; olderFailed: boolean };

const EMPTY_STATE: ChatState = { messages: [], loaded: false, hasMore: false, newestFailed: false, olderFailed: false };
const RECONNECT_DELAY_MS = 3000;
const ECHO_TIMEOUT_MS = 10_000;
const chatUrl = `${config.apiUrl.replace(/^http/, 'ws')}${paths.chatNative}`;
const newUuid = () => `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;
const subscribeNothing = () => () => undefined;

function createChat(conversationId: string) {
  const session = currentSession();
  let state = EMPTY_STATE;
  let loadingOlder = false;
  let generation = 0;
  let client: Client | null = null;
  let paused = false;
  let unsent: ChatMessage[] = [];
  let published = new Set<ChatMessage>();
  let reading: Promise<unknown> = Promise.resolve();
  const listeners = new Set<() => void>();

  const setState = (update: Partial<ChatState>) => {
    state = { ...state, ...update };
    listeners.forEach(listener => listener());
  };
  const oldestSaved = () => state.messages.findLast(message => !message.pending);

  function markRead() {
    // best effort: opening the conversation again marks it read again
    reading = api.put(paths.conversationRead(conversationId)).catch(() => undefined);
  }

  async function loadNewest() {
    const sent = state.messages.filter(message => message.pending && !unsent.includes(message)).reverse();
    const earlier = sent.filter(message => !published.has(message));
    const started = ++generation;
    try {
      const slice = await api.get<Api.SliceMessageResponse>(paths.conversationMessages(conversationId));
      if (started !== generation) return;
      const known = new Set(state.messages.map(message => message.id));
      const copies = slice.content.filter(message => !known.has(message.id)).reverse();
      // pages carry no uuid: a sent message is saved when the page brings its sender's same text from after it was sent
      const confirmed = sent.filter(message => {
        const copy = copies.findIndex(
          item => item.sender.id === message.sender.id && item.content === message.content && item.insertedAt > (message.sentAfter ?? '')
        );
        if (copy !== -1) copies.splice(copy, 1);
        return copy !== -1;
      });
      const newest = slice.content[0]?.insertedAt ?? '';
      const oldest = slice.content.at(-1)?.insertedAt ?? '';
      const lost = earlier.filter(
        message => state.messages.includes(message) && !confirmed.includes(message) && (slice.last || oldest <= (message.sentAfter ?? ''))
      );
      const ids = new Set<number | undefined>(slice.content.map(message => message.id));
      const joined = state.loaded && slice.content.some(message => known.has(message.id));
      const above = state.messages.filter(message =>
        message.pending
          ? !confirmed.includes(message) && (!earlier.includes(message) || lost.includes(message))
          : !ids.has(message.id) && message.insertedAt > newest
      );
      const below = joined ? state.messages.filter(message => !message.pending && !ids.has(message.id) && message.insertedAt < oldest) : [];
      setState({
        messages: [...above, ...slice.content, ...below],
        loaded: true,
        hasMore: joined ? state.hasMore : !slice.last,
        newestFailed: false,
        olderFailed: joined && state.olderFailed,
      });
      lost.forEach(queue);
    } catch {
      if (started === generation) setState({ newestFailed: true });
    }
  }

  async function loadOlder() {
    const oldest = oldestSaved();
    if (loadingOlder || !state.hasMore || !oldest) return;
    loadingOlder = true;
    try {
      const slice = await api.get<Api.SliceMessageResponse>(paths.conversationMessages(conversationId), { cursor: oldest.insertedAt });
      if (oldestSaved()?.id !== oldest.id) return;
      setState({
        messages: [...state.messages, ...slice.content],
        hasMore: !slice.last,
        olderFailed: false,
      });
    } catch {
      if (oldestSaved()?.id === oldest.id) setState({ olderFailed: true });
    } finally {
      loadingOlder = false;
    }
  }

  function onMessage(frame: IMessage) {
    const message: MessageDef = JSON.parse(frame.body);
    if (message.uuid && state.messages.some(item => item.pending && item.uuid === message.uuid)) {
      const others = state.messages.filter(item => item.id !== message.id);
      setState({ messages: others.map(item => (item.pending && item.uuid === message.uuid ? message : item)) });
      return;
    }
    if (state.messages.some(item => item.id === message.id)) return;
    markRead();
    setState({ messages: [message, ...state.messages] });
  }

  function onUpdate(frame: IMessage) {
    const message: MessageDef = JSON.parse(frame.body);
    setState({ messages: state.messages.map(item => (item.id === message.id ? message : item)) });
  }

  function publish(message: ChatMessage) {
    published.add(message);
    client?.publish({
      destination: paths.chatSend(conversationId),
      body: JSON.stringify({ content: message.content, uuid: message.uuid }),
    });
    const connection = published;
    setTimeout(() => {
      // the backend sends no heartbeats, so a connection that died without closing shows only as a missing echo
      if (connection === published && client?.connected && state.messages.includes(message)) client.forceDisconnect();
    }, ECHO_TIMEOUT_MS);
  }

  function queue(message: ChatMessage) {
    if (client?.connected) publish(message);
    else unsent.push(message);
  }

  function connect() {
    let token: string | null = null;
    const stomp: Client = new Client({
      brokerURL: chatUrl,
      reconnectDelay: RECONNECT_DELAY_MS,
      forceBinaryWSFrames: true,
      appendMissingNULLonIncoming: true,
      discardWebsocketOnCommFailure: true,
      beforeConnect: async (): Promise<void> => {
        token = await getAccessToken();
        if (session !== currentSession()) return stomp.deactivate();
        stomp.connectHeaders = token ? { Authorization: `Bearer ${token}` } : {};
      },
      onConnect: () => {
        published = new Set();
        stomp.subscribe(paths.chatTopic(conversationId), onMessage);
        stomp.subscribe(paths.chatUpdatesTopic(conversationId), onUpdate);
        void loadNewest();
        markRead();
        const queued = unsent;
        unsent = [];
        queued.forEach(publish);
      },
      onStompError: () => {
        if (token) void refreshRejectedToken(token);
      },
    });
    client = stomp;
    stomp.activate();
  }

  function start() {
    paused = false;
    void loadNewest();
    markRead();
    connect();
  }

  function stop() {
    generation += 1;
    void client?.deactivate();
    client = null;
    void reading.then(refreshConversations);
  }

  return {
    session,
    subscribe(listener: () => void) {
      listeners.add(listener);
      if (listeners.size === 1) start();
      return () => {
        listeners.delete(listener);
        if (!listeners.size) stop();
      };
    },
    getSnapshot: () => state,
    isOpen: () => listeners.size > 0,
    pause() {
      if (!client) return;
      void client.deactivate();
      client = null;
      paused = true;
    },
    resume() {
      if (!paused || !listeners.size) return;
      paused = false;
      connect();
    },
    loadNewest,
    loadOlder,
    reload() {
      void loadNewest();
      markRead();
    },
    send(content: string, sender: UserTeaserDef) {
      const sentAfter = state.messages.find(item => !item.pending)?.insertedAt;
      const message: ChatMessage = {
        uuid: newUuid(),
        content,
        sender,
        status: 'SENT',
        insertedAt: new Date().toISOString(),
        pending: true,
        sentAfter,
      };
      setState({ messages: [message, ...state.messages] });
      queue(message);
    },
  };
}

const chats = new Map<string, ReturnType<typeof createChat>>();

AppState.addEventListener('change', appState => {
  if (appState === 'active') chats.forEach(chat => chat.resume());
  if (appState === 'background') chats.forEach(chat => chat.pause());
});

function getChat(conversationId: string) {
  const existing = chats.get(conversationId);
  if (existing?.session === currentSession()) return existing;
  const chat = createChat(conversationId);
  chats.set(conversationId, chat);
  return chat;
}

export const isChatOpen = (conversationId: string) => chats.get(conversationId)?.isOpen() ?? false;

export function reloadOpenChat(conversationId: string) {
  const chat = chats.get(conversationId);
  if (chat?.isOpen()) chat.reload();
}

export default function useChat(conversationId: string, focused: boolean) {
  const chat = getChat(conversationId);
  const state = useSyncExternalStore(focused ? chat.subscribe : subscribeNothing, chat.getSnapshot);
  return { ...state, loadNewest: chat.loadNewest, loadOlder: chat.loadOlder, send: chat.send };
}
