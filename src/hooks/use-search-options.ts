import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type { Option } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';

export default function useSearchOptions() {
  const { data: languages = [], mutate: reloadLanguages } = useSWR<Api.LanguageResponse[]>(paths.commonsLanguages);
  return {
    languages: languages.map((language): Option => ({ label: language.description ?? '', value: language.code })),
    reload: () => {
      if (!languages.length) reloadLanguages();
    },
  };
}
