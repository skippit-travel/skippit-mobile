import { Platform } from 'react-native';
import * as Notifications from 'expo-notifications';
import { AndroidImportance } from 'expo-notifications';
import * as SecureStore from 'expo-secure-store';
import { backendFetch } from '@/actions/backend-client';
import { paths } from '@/actions/paths';
import { i18n } from '@/i18n/use-i18n';
import { config } from '@/utils/config';

const PERMISSION_ASKED_KEY = 'skippit.notifications-asked';
const REGISTERED_TOKEN_KEY = 'skippit.push-token';

let registration: Promise<void> = Promise.resolve();
const projectId = config.eas.projectId;
const expoTokenAvailable = Boolean(projectId) && (Platform.OS !== 'android' || config.androidPushEnabled);

async function notificationsAllowed() {
  await Notifications.setNotificationChannelAsync('default', {
    name: i18n.t('app.notifications.channel'),
    importance: AndroidImportance.HIGH,
  });
  const current = await Notifications.getPermissionsAsync();
  if (current.granted || !current.canAskAgain) return current.granted;
  if (Platform.OS === 'android') {
    // Android reports a permission it never asked for as denied, the same as one refused once
    if (await SecureStore.getItemAsync(PERMISSION_ASKED_KEY)) return false;
    await SecureStore.setItemAsync(PERMISSION_ASKED_KEY, 'yes');
  }
  return (await Notifications.requestPermissionsAsync()).granted;
}

async function readDeviceToken() {
  if (config.stubPushToken) return config.stubPushToken;
  return (await Notifications.getExpoPushTokenAsync({ projectId })).data;
}

async function register(sessionBearer: () => Promise<string | null>) {
  if (!config.stubPushToken && !expoTokenAvailable) return;
  try {
    if (!(await notificationsAllowed())) return;
    const token = await readDeviceToken();
    const bearer = await sessionBearer();
    if (!bearer) return;
    await SecureStore.setItemAsync(REGISTERED_TOKEN_KEY, token);
    await backendFetch('POST', paths.pushDevices, { body: { token }, token: bearer });
    // the session ended while the request was on its way: a logout may have deleted the device first, and a next session registers after this
    if (!(await sessionBearer())) await backendFetch('DELETE', paths.pushDevices, { body: { token }, token: bearer });
  } catch {
    // push is best effort: the next sign-in or app start registers the device again
  }
}

const registeredToken = () =>
  SecureStore.getItemAsync(REGISTERED_TOKEN_KEY).catch(() => {
    // an unreadable store, such as one whose key the OS dropped after a restore from backup, holds no token
    return null;
  });

export function registerPushDevice(sessionBearer: () => Promise<string | null>) {
  registration = registration.then(() => register(sessionBearer));
}

export async function hasPushDevice() {
  return (await registeredToken()) !== null;
}

async function unregister(bearer: string) {
  const token = await registeredToken();
  if (!token) return;
  try {
    await SecureStore.deleteItemAsync(REGISTERED_TOKEN_KEY);
    await backendFetch('DELETE', paths.pushDevices, { body: { token }, token: bearer });
  } catch {
    // the device is signed out either way; the next sign-in on it moves the token to that account
  }
}

export function unregisterPushDevice(bearer: string) {
  registration = registration.then(() => unregister(bearer));
  return registration;
}
