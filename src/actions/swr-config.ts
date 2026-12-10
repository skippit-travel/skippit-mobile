import type { SWRConfiguration } from 'swr';
import { fetcher, type ApiKey } from '@/actions/api';

export const swrConfig: SWRConfiguration = {
  fetcher: (key: ApiKey) => fetcher(key),
  revalidateOnFocus: false,
  shouldRetryOnError: false,
};
