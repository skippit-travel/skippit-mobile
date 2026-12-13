import { useState } from 'react';
import useSWRInfinite from 'swr/infinite';
import type { Query } from '@/actions/api';
import { swrConfig } from '@/actions/swr-config';
import type PageDef from '@/utils/shapes/page-def';

const isLastPage = (page: PageDef<unknown>) => page.page.number >= page.page.totalPages - 1;

export default function useSearchResults<T>(path: string | null, query: Query) {
  const [refreshing, setRefreshing] = useState(false);
  // swr/infinite does not see the SWRConfig provider's fetcher and options in the app's bundle, so it takes them itself
  const { data, error, size, setSize, mutate, isLoading } = useSWRInfinite<
    PageDef<T>,
    Error,
    (index: number, previous: PageDef<T> | null) => [string, Query] | null
  >((index, previous) => (!path || (previous && isLastPage(previous)) ? null : [path, { ...query, page: index }]), swrConfig);
  const last = data?.at(-1);
  const loadingMore = !!data && size > data.length && !error;
  const hasMore = !!last && !isLastPage(last);

  async function refresh() {
    setRefreshing(true);
    try {
      await mutate();
    } finally {
      setRefreshing(false);
    }
  }

  return {
    items: data?.flatMap(page => page.content),
    error,
    isLoading,
    loadingMore,
    hasMore,
    refreshing,
    refresh,
    retry: () => mutate(),
    loadMore: () => {
      if (hasMore && !loadingMore && !error) setSize(size + 1);
    },
  };
}
