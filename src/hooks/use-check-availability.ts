import useSWR, { mutate } from 'swr';
import { paths } from '@/actions/paths';
import { offerInEuros } from '@/utils/money';
import type * as Api from '@/utils/shapes/api-types';

export const refreshAvailability = (id: string) =>
  mutate(
    key =>
      Array.isArray(key) &&
      [paths.availability, paths.availabilityCheck(id), paths.productYacht(id), paths.productYachtCalendar(id)].includes(key[0])
  );

export default function useCheckAvailability(id: string | null, from?: string, to?: string) {
  const { data: dates } = useSWR<string[]>(id ? [paths.availability, { product: id }] : null);
  const dated = !!id && !!from && !!to;
  const {
    data: check,
    error,
    mutate,
  } = useSWR<Api.AvailabilityCheckResponse, Error>(id && dated ? [paths.availabilityCheck(id), { from, to }] : null);
  return {
    isDayDisabled: (day: string) => !!dates && !dates.includes(day),
    offer: dated && check ? offerInEuros(check.offer) : undefined,
    checking: dated && !check && !error,
    checkFailed: dated && !!error,
    retryCheck: () => mutate(),
  };
}
