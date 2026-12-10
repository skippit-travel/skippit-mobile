import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type { Option } from '@/utils/search';

export default function useSearchOptions() {
  const { data: locations = [], mutate: reloadLocations } = useSWR<{ name: string; code: string }[]>(paths.commonsLocations);
  const { data: languages = [], mutate: reloadLanguages } = useSWR<{ description: string; code: string }[]>(paths.commonsLanguages);
  return {
    locations: locations.map((location): Option => ({ label: location.name, value: location.code })),
    languages: languages.map((language): Option => ({ label: language.description, value: language.code })),
    reload: () => {
      if (!locations.length) reloadLocations();
      if (!languages.length) reloadLanguages();
    },
  };
}
