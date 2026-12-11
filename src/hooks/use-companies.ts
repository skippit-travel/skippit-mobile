import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type * as Api from '@/utils/shapes/api-types';

export default function useCompanies() {
  const { data, error, mutate } = useSWR<Api.CompanyDetailsResponse[], Error>(paths.companies);
  return { companies: data?.filter(({ status }) => status !== 'DELETED'), error, mutate };
}
