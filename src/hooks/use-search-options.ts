import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type { Option } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';

export default function useSearchOptions() {
  const { data: languages = [], mutate: reloadLanguages } = useSWR<Api.LanguageResponse[]>(paths.commonsLanguages);
  const { data: categories = [], mutate: reloadCategories } = useSWR<Api.YachtCategoryResponse[]>(paths.yachtCategories);
  return {
    languages: languages.map((language): Option => ({ label: language.description ?? '', value: language.code })),
    categories: categories.map((category): Option => ({ label: category.name, value: String(category.id) })),
    reload: () => {
      if (!languages.length) reloadLanguages();
      if (!categories.length) reloadCategories();
    },
  };
}
