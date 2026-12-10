import * as Notifications from 'expo-notifications';
import { pushPath } from '@/push/notifications';

const tappedPath = (response: Notifications.NotificationResponse | null) =>
  response ? pushPath(response.notification.request.content.data) : null;

export function redirectSystemPath({ path, initial }: { path: string; initial: boolean }) {
  if (!initial) return path;
  const launchedBy = tappedPath(Notifications.getLastNotificationResponse());
  Notifications.clearLastNotificationResponse();
  return launchedBy ?? path;
}

export function legacy_subscribe(listener: (url: string) => void) {
  const subscription = Notifications.addNotificationResponseReceivedListener(response => {
    Notifications.clearLastNotificationResponse();
    const path = tappedPath(response);
    if (path) listener(path);
  });
  return () => subscription.remove();
}
