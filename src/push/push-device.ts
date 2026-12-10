import { Platform } from 'react-native';
import * as Notifications from 'expo-notifications';
import { AndroidImportance } from 'expo-notifications';
import * as SecureStore from 'expo-secure-store';
import { backendFetch } from '@/actions/backend-client';
import { paths } from '@/actions/paths';
import { i18n } from '@/i18n/use-i18n';
import { config } from '@/utils/config';

const PERMISSION_ASKED_KEY = 'skippit.notifications-asked';
const projectId = config.eas.projectId;
const expoTokenAvailable = Boolean(projectId) && (Platform.OS !== 'android' || config.androidPushEnabled);
let deviceToken: string | null = null;

async function notificationsAllowed() {
  await Notifications.setNotificationChannelAsync('default', {
    name: i18n.t('app.notifications.channel'),
    importance: AndroidImportance.HIGH,
  });
  const current = await Notifications.getPermissionsAsync();
  if (current.granted || !current.canAskAgain || (await SecureStore.getItemAsync(PERMISSION_ASKED_KEY))) return current.granted;
  await SecureStore.setItemAsync(PERMISSION_ASKED_KEY, 'yes');
  return (await Notifications.requestPermissionsAsync()).granted;
}

async function readDeviceToken() {
  if (config.stubPushToken) return config.stubPushToken;
  return (await Notifications.getExpoPushTokenAsync({ projectId })).data;
}

export const hasPushDevice = () => deviceToken !== null;

export async function registerPushDevice(sessionBearer: () => Promise<string | null>) {
  if (!config.stubPushToken && !expoTokenAvailable) return;
  try {
    if (!(await notificationsAllowed())) return;
    const token = await readDeviceToken();
    const bearer = await sessionBearer();
    if (!bearer) return;
    deviceToken = token;
    await backendFetch('POST', paths.pushDevices, { body: { token }, token: bearer });
  } catch {
    // push is best effort: the next sign-in or app start registers the device again
  }
}

export async function unregisterPushDevice(bearer: string) {
  const token = deviceToken;
  deviceToken = null;
  if (!token) return;
  try {
    await backendFetch('DELETE', paths.pushDevices, { body: { token }, token: bearer });
  } catch {
    // the device is signed out either way; the backend drops the token when Expo reports it unregistered
  }
}
