import * as Notifications from 'expo-notifications';
import { mutate } from 'swr';
import { paths } from '@/actions/paths';
import { isChatOpen, reloadOpenChat } from '@/hooks/use-chat';
import { refreshConversations } from '@/hooks/use-conversations-page';
import { refreshTrips } from '@/hooks/use-trips-page';

type PushData = Record<string, unknown> | undefined;

const idOf = (value: unknown) => (typeof value === 'number' || typeof value === 'string' ? String(value) : null);

export function pushPath(data: PushData) {
  const conversationId = idOf(data?.conversationId);
  const bookingId = idOf(data?.bookingId);
  if (data?.type === 'message' && conversationId) return `/messages/${conversationId}`;
  if (data?.type === 'booking' && bookingId) return `/trips/${bookingId}`;
  return null;
}

const dataOf = (notification: Notifications.Notification): PushData => notification.request.content.data;

Notifications.setNotificationHandler({
  handleNotification: async notification => {
    const data = dataOf(notification);
    const conversationId = idOf(data?.conversationId);
    const show = !(data?.type === 'message' && conversationId && isChatOpen(conversationId));
    return { shouldShowBanner: show, shouldShowList: show, shouldPlaySound: show, shouldSetBadge: false };
  },
});

const isConversation = (key: unknown) => typeof key === 'string' && /^\/api\/conversations\/[^/]+$/.test(key);

export function refreshFor(data: PushData) {
  const bookingId = idOf(data?.bookingId);
  const conversationId = idOf(data?.conversationId);
  if (data?.type === 'message') void refreshConversations();
  if (data?.type === 'message' && conversationId) reloadOpenChat(conversationId);
  if (data?.type === 'booking' && bookingId) {
    void mutate(paths.booking(bookingId));
    void mutate(isConversation);
    void refreshTrips();
  }
}

Notifications.addNotificationReceivedListener(notification => refreshFor(dataOf(notification)));
