import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type CompanyDef from '@/utils/shapes/company-def';

export default function useCompanies() {
  const { data, error, isLoading, mutate } = useSWR<(CompanyDef & { id: number })[], Error>(paths.companies);
  return { companies: data?.filter(({ status }) => status !== 'DELETED'), error, isLoading, mutate };
}
