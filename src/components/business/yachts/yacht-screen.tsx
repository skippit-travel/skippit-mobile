import type { ReactNode } from 'react';
import { ActivityIndicator, StyleSheet } from 'react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { refreshYachts } from '@/actions/refresh';
import RequestFailed from '@/components/general/request-failed';
import { colors, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

export type OwnerYacht = Api.OwnerYachtResponse;

export type YachtEditing = {
  yacht: OwnerYacht;
  options: Api.OwnerYachtOptionsResponse;
  editable: (group: Api.SourceGroup) => boolean;
  reload: () => Promise<unknown>;
};

type Props = { id: string; children: (editing: YachtEditing) => ReactNode };

const YachtScreen = ({ id, children }: Props) => {
  const { data: yacht, error, mutate } = useSWR<OwnerYacht, Error>(paths.ownerYacht(id));
  const {
    data: options,
    error: optionsError,
    mutate: mutateOptions,
  } = useSWR<Api.OwnerYachtOptionsResponse, Error>(paths.ownerYachtOptions);
  if (yacht && options) {
    const locked = yacht.status === 'PENDING';
    const editable = (group: Api.SourceGroup) => !locked && (yacht.sources.find(source => source.group === group)?.editable ?? true);
    return children({
      yacht,
      options,
      editable,
      reload: refreshYachts,
    });
  }
  if (error || optionsError) return <RequestFailed onRetry={() => Promise.all([mutate(), mutateOptions()])} style={styles.message} />;
  return <ActivityIndicator color={colors.primary} style={styles.loading} />;
};

export default YachtScreen;

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { padding: space(5) },
});
