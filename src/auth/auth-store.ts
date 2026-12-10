import { useSyncExternalStore } from 'react';
import { mutate } from 'swr';
import * as SecureStore from 'expo-secure-store';
import { ApiError, backendFetch } from '@/actions/backend-client';
import { paths } from '@/actions/paths';
import { decodeJwt, isExpired } from '@/auth/jwt-utils';
import { hasPushDevice, registerPushDevice, unregisterPushDevice } from '@/push/push-device';

type Jwt = { accessToken: string; expiration: number; authorities: string[]; userId: number };
export type IdToken = { id: number; name?: string; username?: string };
export type Tokens = { token_type: 'Bearer'; access_token: string; refresh_token?: string; id_token?: IdToken };
type AuthState = { initialized: boolean; jwt: Jwt | null; idToken: IdToken | null };

const REFRESH_TOKEN_KEY = 'skippit.refresh-token';
const initialState: AuthState = { initialized: false, jwt: null, idToken: null };

let state = initialState;
let refreshTokenValue: string | null = null;
let restorePromise: Promise<unknown> | null = null;
let refreshPromise: Promise<string | null> | null = null;
let session = 0;
const listeners = new Set<() => void>();

function setState(next: Partial<AuthState>) {
  state = { ...state, ...next };
  listeners.forEach(listener => listener());
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

function useAuthState() {
  return useSyncExternalStore(subscribe, () => state);
}

export function useAuthenticated() {
  const { initialized, jwt } = useAuthState();
  return { initialized, isAuthenticated: Boolean(jwt), authorities: jwt?.authorities ?? [], userId: jwt?.userId };
}

export function useIdToken() {
  const { initialized, idToken } = useAuthState();
  return { ...idToken, initialized };
}

export const isTokens = (data: unknown): data is Tokens =>
  typeof data === 'object' && data !== null && (data as Tokens).token_type === 'Bearer';

function storeRefreshToken(token: string | null) {
  refreshTokenValue = token;
  void (token ? SecureStore.setItemAsync(REFRESH_TOKEN_KEY, token) : SecureStore.deleteItemAsync(REFRESH_TOKEN_KEY));
}

function load(tokens: Tokens) {
  const decoded = decodeJwt(tokens.access_token);
  if (tokens.refresh_token) storeRefreshToken(tokens.refresh_token);
  setState({
    initialized: true,
    jwt: {
      accessToken: tokens.access_token,
      expiration: decoded.exp,
      authorities: decoded.authorities.split(','),
      userId: Number(decoded.jti),
    },
    idToken: tokens.id_token ?? state.idToken,
  });
}

const PUBLIC_API = /^\/api\/(commons|search|product|availability)(\/|$)/;

const isUserData = (key: unknown) => {
  const path = Array.isArray(key) ? key[0] : key;
  return typeof path === 'string' && path.startsWith('/api/') && (!PUBLIC_API.test(path) || path.endsWith('/me-info'));
};

function endSession(revalidate: boolean) {
  session += 1;
  refreshPromise = null;
  if (state.jwt) mutate(isUserData, undefined, { revalidate });
}

function clearSession() {
  endSession(false);
  storeRefreshToken(null);
  setState({ initialized: true, jwt: null, idToken: null });
}

export const currentSession = () => session;

function registerDevice() {
  const startedIn = session;
  void registerPushDevice(async () => (startedIn === session ? getAccessToken() : null));
}

export function startSession(tokens: Tokens) {
  endSession(true);
  load(tokens);
  registerDevice();
}

async function readStoredSession() {
  let stored: string | null;
  try {
    stored = await SecureStore.getItemAsync(REFRESH_TOKEN_KEY);
  } catch {
    // an unreadable store, such as one whose key the OS dropped after a restore from backup, holds no session
    stored = null;
  }
  if (state.initialized) return;
  if (!stored) return setState({ initialized: true });
  refreshTokenValue = stored;
  if (await refreshToken()) registerDevice();
}

export function restoreSession() {
  restorePromise ??= readStoredSession();
  return restorePromise;
}

const TRANSIENT_STATUSES = [408, 429];

function keepForRetry() {
  if (!state.jwt) setState({ initialized: true });
  return null;
}

function refreshToken() {
  if (refreshPromise) return refreshPromise;
  const token = refreshTokenValue;
  if (!token) {
    clearSession();
    return Promise.resolve(null);
  }
  const startedIn = session;
  const settle = () => {
    if (refreshPromise === promise) refreshPromise = null;
  };
  const promise: Promise<string | null> = backendFetch<Tokens>('POST', paths.authRefresh, {
    body: { grant_type: 'refresh_token', scope: 'token idtoken', refresh_token: token },
  }).then(
    tokens => {
      settle();
      if (startedIn !== session) return null;
      if (!isTokens(tokens)) return keepForRetry();
      load(tokens);
      return tokens.access_token;
    },
    (error: unknown) => {
      settle();
      // A 4xx other than a timeout or rate limit means the backend refused the refresh token: the session is
      // over. When the backend is unreachable (network error, a proxy's 5xx, 408 or 429) a running session is
      // kept for a later retry and the stored token stays, while a first restoration settles as logged out.
      const refused = error instanceof ApiError && error.status < 500 && !TRANSIENT_STATUSES.includes(error.status);
      if (startedIn !== session) return null;
      if (refused) clearSession();
      else keepForRetry();
      return null;
    }
  );
  refreshPromise = promise;
  return promise;
}

export async function getAccessToken() {
  await restoreSession();
  if (refreshPromise) await refreshPromise;
  if (!state.jwt) return null;
  if (!isExpired(state.jwt.expiration)) return state.jwt.accessToken;
  return refreshToken();
}

export function refreshRejectedToken(rejected: string) {
  if (state.jwt && state.jwt.accessToken !== rejected) return Promise.resolve(state.jwt.accessToken);
  return refreshToken();
}

export async function logout() {
  const bearer = (await hasPushDevice()) ? await getAccessToken() : null;
  const token = refreshTokenValue;
  clearSession();
  if (bearer) await unregisterPushDevice(bearer);
  if (token) await backendFetch('POST', paths.authRevoke, { body: { refresh_token: token } });
}
