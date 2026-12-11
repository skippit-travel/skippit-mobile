import type { ReactNode } from 'react';
import { ActivityIndicator, StyleSheet } from 'react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import RequestFailed from '@/components/general/request-failed';
import { colors, space } from '@/styles/theme';
import type { ListingResponse } from '@/utils/shapes/listing-def';

type Props = { id: string; children: (listing: ListingResponse, reload: () => Promise<unknown>) => ReactNode };

const ListingScreen = ({ id, children }: Props) => {
  const { data: listing, error, mutate } = useSWR<ListingResponse, Error>(paths.businessSkipper(id));
  if (listing) return children(listing, () => mutate());
  if (error) return <RequestFailed onRetry={() => mutate()} style={styles.message} />;
  return <ActivityIndicator color={colors.primary} style={styles.loading} />;
};

export default ListingScreen;

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { padding: space(5) },
});
