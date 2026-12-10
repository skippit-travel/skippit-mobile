import { useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { Client, type IMessage } from '@stomp/stompjs';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { currentSession, getAccessToken, refreshRejectedToken } from '@/auth/auth-store';
import { refreshConversations } from '@/hooks/use-conversations-page';
import { config } from '@/utils/config';
import type { MessageDef, UserTeaserDef } from '@/utils/shapes/conversation-def';

export type ChatMessage = MessageDef & { pending?: boolean };
type ChatState = { messages: ChatMessage[]; loaded: boolean; hasMore: boolean; failed: 'newest' | 'older' | null; hasNew: boolean };
type MessagesSlice = { content: MessageDef[]; last: boolean };

const EMPTY_STATE: ChatState = { messages: [], loaded: false, hasMore: false, failed: null, hasNew: false };
const RECONNECT_DELAY_MS = 3000;
const chatUrl = `${config.apiUrl.replace(/^http/, 'ws')}${paths.chatNative}`;
const newUuid = () => `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;
const subscribeNothing = () => () => undefined;

function createChat(conversationId: string) {
  const session = currentSession();
  let state = EMPTY_STATE;
  let following = true;
  let loading = false;
  let generation = 0;
  let client: Client | null = null;
  let paused = false;
  let unsent: ChatMessage[] = [];
  let reading: Promise<unknown> = Promise.resolve();
  const listeners = new Set<() => void>();

  const setState = (update: Partial<ChatState>) => {
    state = { ...state, ...update };
    listeners.forEach(listener => listener());
  };

  function markRead() {
    // best effort: opening the conversation again marks it read again
    reading = api.put(paths.conversationRead(conversationId)).catch(() => undefined);
  }

  async function loadNewest(unconfirmed: ChatMessage[]) {
    const started = ++generation;
    loading = true;
    try {
      const slice = await api.get<MessagesSlice>(paths.conversationMessages(conversationId));
      if (started !== generation) return;
      const known = new Set(state.messages.map(message => message.id));
      const fresh = slice.content.filter(message => !known.has(message.id));
      // pages carry no uuid: a message published on an earlier connection and never echoed was saved if the page brings it, else it was lost
      const lost = unconfirmed.filter(message => {
        const saved = fresh.findIndex(item => item.sender.id === message.sender.id && item.content === message.content);
        if (saved === -1) return true;
        fresh.splice(saved, 1);
        return false;
      });
      const ids = new Set(slice.content.map(message => message.id));
      const newest = slice.content[0]?.insertedAt ?? '';
      const oldest = slice.content.at(-1)?.insertedAt ?? '';
      const joined = slice.content.some(message => known.has(message.id));
      const above = state.messages.filter(message =>
        message.pending ? !unconfirmed.includes(message) || lost.includes(message) : !ids.has(message.id) && message.insertedAt > newest,
      );
      const below = joined ? state.messages.filter(message => !message.pending && !ids.has(message.id) && message.insertedAt < oldest) : [];
      setState({
        messages: [...above, ...slice.content, ...below],
        loaded: true,
        hasMore: joined ? state.hasMore : !slice.last,
        failed: null,
        hasNew: state.hasNew || (state.loaded && !following && fresh.length > 0),
      });
      lost.forEach(queue);
    } catch {
      if (started === generation) setState({ failed: 'newest' });
    } finally {
      if (started === generation) loading = false;
    }
  }

  function reload() {
    return loadNewest(state.messages.filter(message => message.pending && !unsent.includes(message)));
  }

  async function loadOlder() {
    const oldest = state.messages.findLast(message => !message.pending);
    if (loading || !state.hasMore || !oldest) return;
    const started = generation;
    loading = true;
    try {
      const slice = await api.get<MessagesSlice>(paths.conversationMessages(conversationId), { cursor: oldest.insertedAt });
      if (started !== generation) return;
      setState({ messages: [...state.messages, ...slice.content], hasMore: !slice.last, failed: null });
    } catch {
      if (started === generation) setState({ failed: 'older' });
    } finally {
      if (started === generation) loading = false;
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
    setState({ messages: [message, ...state.messages], hasNew: state.hasNew || !following });
  }

  function onUpdate(frame: IMessage) {
    const message: MessageDef = JSON.parse(frame.body);
    setState({ messages: state.messages.map(item => (item.id === message.id ? message : item)) });
  }

  function publish(message: ChatMessage) {
    client?.publish({ destination: paths.chatSend(conversationId), body: JSON.stringify({ content: message.content, uuid: message.uuid }) });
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
      beforeConnect: async (): Promise<void> => {
        token = await getAccessToken();
        if (session !== currentSession()) return stomp.deactivate();
        stomp.connectHeaders = token ? { Authorization: `Bearer ${token}` } : {};
      },
      onConnect: () => {
        stomp.subscribe(paths.chatTopic(conversationId), onMessage);
        stomp.subscribe(paths.chatUpdatesTopic(conversationId), onUpdate);
        void reload();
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
    following = true;
    paused = false;
    setState({ hasNew: false });
    void reload();
    markRead();
    connect();
  }

  function stop() {
    generation += 1;
    loading = false;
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
    loadOlder,
    retry: () => (state.failed === 'older' ? loadOlder() : reload()),
    send(content: string, sender: UserTeaserDef) {
      const message: ChatMessage = { uuid: newUuid(), content, sender, status: 'SENT', insertedAt: new Date().toISOString(), pending: true };
      following = true;
      setState({ messages: [message, ...state.messages], hasNew: false });
      queue(message);
    },
    setFollowing(isFollowing: boolean) {
      following = isFollowing;
      if (isFollowing && state.hasNew) setState({ hasNew: false });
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

export default function useChat(conversationId: string, focused: boolean) {
  const chat = getChat(conversationId);
  const state = useSyncExternalStore(focused ? chat.subscribe : subscribeNothing, chat.getSnapshot);
  return { ...state, loadOlder: chat.loadOlder, retry: chat.retry, send: chat.send, setFollowing: chat.setFollowing };
}
