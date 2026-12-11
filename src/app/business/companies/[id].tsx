import { ActivityIndicator, StyleSheet } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import CompanyEditor from '@/components/business/company-editor';
import RequestFailed from '@/components/general/request-failed';
import { colors, space } from '@/styles/theme';
import type CompanyDef from '@/utils/shapes/company-def';

export default function CompanyScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const { data: company, error, mutate } = useSWR<CompanyDef, Error>(paths.company(id));
  if (company) return <CompanyEditor stored={company} />;
  if (error) return <RequestFailed onRetry={() => mutate()} style={styles.message} />;
  return <ActivityIndicator color={colors.primary} style={styles.loading} />;
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { padding: space(5) },
});
