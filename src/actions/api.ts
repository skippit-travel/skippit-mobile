import { ApiError, backendFetch, type Method, type Query } from '@/actions/backend-client';
import { paths } from '@/actions/paths';
import { currentSession, getAccessToken, isTokens, refreshRejectedToken, startSession } from '@/auth/auth-store';

export { ApiError } from '@/actions/backend-client';
export type { Query } from '@/actions/backend-client';
export type ApiKey = string | readonly [string, Query];

const API_PATH = /^\/api(\/|$)/;
const TOKEN_REFUSED = [401, 403];

async function request<T>(method: Method, path: string, body?: unknown, query?: Query): Promise<T> {
  const token = API_PATH.test(path) ? await getAccessToken() : null;
  const sentIn = currentSession();
  const send = (bearer: string | null) => backendFetch<T>(method, path, { body, query, token: bearer });
  let data: T;
  try {
    data = await send(token);
  } catch (error) {
    if (!token || !(error instanceof ApiError && TOKEN_REFUSED.includes(error.status))) throw error;
    const fresh = await refreshRejectedToken(token);
    if (!fresh) throw error;
    data = await send(fresh);
  }
  if (isTokens(data) && path !== paths.authRefresh && sentIn === currentSession()) startSession(data);
  return data;
}

const api = {
  get: <T>(path: string, query?: Query) => request<T>('GET', path, undefined, query),
  post: <T>(path: string, body?: unknown, query?: Query) => request<T>('POST', path, body, query),
  put: <T>(path: string, body?: unknown, query?: Query) => request<T>('PUT', path, body, query),
  del: <T>(path: string, query?: Query) => request<T>('DELETE', path, undefined, query),
};

export default api;

export function fetcher<T>(key: ApiKey): Promise<T> {
  const [path, query] = typeof key === 'string' ? [key] : key;
  return api.get<T>(path, query);
}
