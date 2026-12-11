import useSWR from 'swr';
import { paths } from '@/actions/paths';
import useI18n from '@/i18n/use-i18n';
import type CommonsDef from '@/utils/shapes/commons-def';

export default function useCommons() {
  const { t } = useI18n();
  const { data } = useSWR<CommonsDef>(paths.commons, { shouldRetryOnError: true });
  return {
    languages: data?.languages.map(({ id, description }) => ({ value: id, label: description ?? '' })) ?? [],
    regions: data?.regions.map(({ id, name }) => ({ value: id, label: name })) ?? [],
    countries: data?.countries.map(({ id, name }) => ({ value: id, label: name })) ?? [],
    areaGroups: data?.areaGroups.map(({ id, code }) => ({ value: id, label: t(code) })) ?? [],
    qualifications: data?.qualifications ?? [],
  };
}
