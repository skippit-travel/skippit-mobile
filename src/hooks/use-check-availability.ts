import useSWR, { mutate } from 'swr';
import { paths } from '@/actions/paths';
import { offerInEuros } from '@/utils/money';
import type * as Api from '@/utils/shapes/api-types';

export const refreshAvailability = (id: string) =>
  mutate(key => Array.isArray(key) && (key[0] === paths.availability || key[0] === paths.availabilityCheck(id)));

export default function useCheckAvailability(id: string, from?: string, to?: string) {
  const { data: dates } = useSWR<string[]>([paths.availability, { product: id }]);
  const dated = !!from && !!to;
  const {
    data: check,
    error,
    mutate,
  } = useSWR<Api.AvailabilityCheckResponse, Error>(dated ? [paths.availabilityCheck(id), { from, to }] : null);
  return {
    isDayDisabled: (day: string) => !!dates && !dates.includes(day),
    offer: dated && check ? offerInEuros(check.offer) : undefined,
    checking: dated && !check && !error,
    checkFailed: dated && !!error,
    retryCheck: () => mutate(),
  };
}
