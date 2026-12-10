import { config } from '@/utils/config';

type QueryValue = string | number | boolean | null | undefined;
export type Query = Record<string, QueryValue | QueryValue[]>;
export type Method = 'GET' | 'POST' | 'PUT' | 'DELETE';
export type RequestOptions = { body?: unknown; query?: Query; token?: string | null };

const AUTHENTICATION_PATH = /^\/authentication(\/|$)/;

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly data: unknown
  ) {
    super(`Backend answered ${status}`);
  }
}

function queryString(query: Query = {}) {
  const pairs = Object.entries(query).flatMap(([key, value]) =>
    (Array.isArray(value) ? value : [value])
      .filter(item => item !== null && item !== undefined)
      .map(item => `${encodeURIComponent(key)}=${encodeURIComponent(String(item))}`)
  );
  return pairs.length ? `?${pairs.join('&')}` : '';
}

async function readBody(response: Response) {
  const text = await response.text();
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}

export async function backendFetch<T>(method: Method, path: string, { body, query, token }: RequestOptions = {}): Promise<T> {
  if (!path.startsWith('/') || path.startsWith('//') || path.includes('\\')) {
    throw new Error(`Backend requests take a relative endpoint path, got "${path}"`);
  }
  const headers: Record<string, string> = { Accept: 'application/json' };
  if (typeof body === 'string') headers['Content-Type'] = 'text/plain';
  else if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (method !== 'GET' && AUTHENTICATION_PATH.test(path)) {
    headers['X-Skippit-Request'] = '1';
    headers['X-Skippit-Client'] = 'native';
  }
  if (token) headers.Authorization = `Bearer ${token}`;
  const response = await fetch(`${config.apiUrl}${path}${queryString(query)}`, {
    method,
    headers,
    body: typeof body === 'string' || body === undefined ? body : JSON.stringify(body),
    credentials: 'omit',
  });
  const data = await readBody(response);
  if (!response.ok) throw new ApiError(response.status, data);
  return data as T;
}
