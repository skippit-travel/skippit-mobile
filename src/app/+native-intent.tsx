import * as Notifications from 'expo-notifications';
import { pushPath, refreshFor } from '@/push/notifications';
import { config } from '@/utils/config';

const tappedPath = (response: Notifications.NotificationResponse | null) =>
  response ? pushPath(response.notification.request.content.data) : null;

function linkedPath(link: string) {
  if (!/^https?:/i.test(link)) return link;
  if (!link.startsWith(`${config.webUrl}/`)) return null;
  return link
    .slice(config.webUrl.length)
    .replace(/^\/el\//, '/')
    .replace(/^\/business(\/messages\/\d)/, '$1');
}

export function redirectSystemPath({ path, initial }: { path: string; initial: boolean }) {
  if (!initial) return linkedPath(path);
  const launchedBy = tappedPath(Notifications.getLastNotificationResponse());
  Notifications.clearLastNotificationResponse();
  return launchedBy ?? linkedPath(path) ?? '/';
}

export function legacy_subscribe(listener: (url: string) => void) {
  const subscription = Notifications.addNotificationResponseReceivedListener(response => {
    Notifications.clearLastNotificationResponse();
    refreshFor(response.notification.request.content.data);
    const path = tappedPath(response);
    if (path) listener(path);
  });
  return () => subscription.remove();
}
