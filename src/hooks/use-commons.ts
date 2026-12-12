import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type * as Api from '@/utils/shapes/api-types';

export default function useCommons() {
  const { data } = useSWR<Api.CommonsDto>(paths.commons, { shouldRetryOnError: true });
  return {
    languages: data?.languages.map(({ id, description }) => ({ value: id, label: description ?? '' })) ?? [],
    countries: data?.countries.map(({ id, name }) => ({ value: id, label: name })) ?? [],
    qualifications: data?.qualifications ?? [],
  };
}
