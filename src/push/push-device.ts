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
const projectId = config.eas.projectId;
const expoTokenAvailable = Boolean(projectId) && (Platform.OS !== 'android' || config.androidPushEnabled);
let registration: Promise<void> = Promise.resolve();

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
  } catch {
    // push is best effort: the next sign-in or app start registers the device again
  }
}

export function registerPushDevice(sessionBearer: () => Promise<string | null>) {
  registration = registration.then(() => register(sessionBearer));
  return registration;
}

export async function hasPushDevice() {
  await registration;
  return (await SecureStore.getItemAsync(REGISTERED_TOKEN_KEY)) !== null;
}

export async function unregisterPushDevice(bearer: string) {
  const token = await SecureStore.getItemAsync(REGISTERED_TOKEN_KEY);
  if (!token) return;
  await SecureStore.deleteItemAsync(REGISTERED_TOKEN_KEY);
  try {
    await backendFetch('DELETE', paths.pushDevices, { body: { token }, token: bearer });
  } catch {
    // the device is signed out either way; the next sign-in on it moves the token to that account
  }
}
