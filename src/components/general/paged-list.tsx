import { useState, type ReactElement, type ReactNode } from 'react';
import { ActivityIndicator, FlatList, RefreshControl, ScrollView, StyleSheet, type StyleProp, type ViewStyle } from 'react-native';
import useSWR from 'swr';
import type { Query } from '@/actions/api';
import { refreshPages } from '@/actions/refresh';
import RequestFailed from '@/components/general/request-failed';
import { colors, space } from '@/styles/theme';
import type PageDef from '@/utils/shapes/page-def';

type ItemsProps<T> = { path: string; query?: Query; page: number; renderItem: (item: T) => ReactElement };

type Props<T> = Omit<ItemsProps<T>, 'page'> & {
  empty: ReactNode;
  header?: ReactNode;
  onRefresh?: () => Promise<unknown>;
  listStyle?: StyleProp<ViewStyle>;
};

const usePage = <T,>(path: string, page: number, query?: Query) => useSWR<PageDef<T>, Error>([path, { ...query, page }]);

const PageItems = <T,>({ path, query, page, renderItem }: ItemsProps<T>) => {
  const { data, error, mutate } = usePage<T>(path, page, query);
  if (data) return data.content.map(renderItem);
  if (!error) return <ActivityIndicator color={colors.primary} style={styles.more} />;
  return <RequestFailed onRetry={() => mutate()} style={styles.more} />;
};

const PagedList = <T,>({ path, query, renderItem, empty, header, onRefresh: refreshMore, listStyle }: Props<T>) => {
  const [pages, setPages] = useState(1);
  const [refreshing, setRefreshing] = useState(false);
  const { data: first, error, mutate } = usePage<T>(path, 0, query);
  const { data: last } = usePage<T>(path, pages - 1, query);
  const hasMore = !!last && last.page.number < last.page.totalPages - 1;

  async function onRefresh() {
    setRefreshing(true);
    try {
      await Promise.all([refreshPages(path), refreshMore?.()]);
    } finally {
      setRefreshing(false);
    }
  }

  if (!first) {
    const status = error ? (
      <RequestFailed onRetry={() => mutate()} style={styles.message} />
    ) : (
      <ActivityIndicator color={colors.primary} style={styles.loading} />
    );
    if (!header) return status;
    return (
      <ScrollView contentContainerStyle={listStyle ?? styles.list}>
        {header}
        {status}
      </ScrollView>
    );
  }
  const refreshControl = <RefreshControl refreshing={refreshing} onRefresh={onRefresh} colors={[colors.primary]} />;
  const refreshFailed = error && (
    <RequestFailed onRetry={() => refreshPages(path)} style={first.content.length ? styles.more : undefined} />
  );
  if (!first.content.length) {
    return (
      <ScrollView contentContainerStyle={styles.message} refreshControl={refreshControl}>
        {refreshFailed}
        {header}
        {empty}
      </ScrollView>
    );
  }
  return (
    <FlatList
      data={Array.from({ length: pages }, (_, page) => page)}
      keyExtractor={page => String(page)}
      renderItem={({ item }) => <PageItems page={item} path={path} query={query} renderItem={renderItem} />}
      onEndReached={() => {
        if (hasMore) setPages(pages + 1);
      }}
      onEndReachedThreshold={0.5}
      refreshControl={refreshControl}
      ListHeaderComponent={
        <>
          {refreshFailed}
          {header}
        </>
      }
      contentContainerStyle={listStyle ?? styles.list}
    />
  );
};

export default PagedList;

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { gap: space(4), padding: space(5) },
  list: { paddingHorizontal: space(5), paddingBottom: space(6) },
  more: { paddingVertical: space(4) },
});
