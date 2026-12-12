import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type { Product } from '@/utils/search';
import type PlaceDef from '@/utils/shapes/place-def';

const NO_PLACES: PlaceDef[] = [];

type Options = { product?: Product; setup?: boolean; enabled: boolean };

export default function usePlaceSearch(query: string, { product, setup, enabled }: Options) {
  const q = query.trim() || undefined;
  const { data = NO_PLACES, isLoading } = useSWR<PlaceDef[]>(enabled ? [paths.places, { q, product, setup: setup || undefined }] : null, {
    keepPreviousData: true,
  });
  return { places: data, isLoading };
}

export function useDepartures(skipperId: string | null, within?: string) {
  const {
    data = NO_PLACES,
    isLoading,
    mutate,
  } = useSWR<PlaceDef[]>(skipperId ? [paths.productCrewDepartures(skipperId), { within }] : null);
  return { departures: data, isLoading, reload: () => mutate() };
}
