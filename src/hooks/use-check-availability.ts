import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { offerInEuros } from '@/utils/money';
import type OfferDef from '@/utils/shapes/offer-def';

export default function useCheckAvailability(id: string, from?: string, to?: string) {
  const { data: dates } = useSWR<string[]>([paths.availability, { product: id }]);
  const { data: check } = useSWR<{ offer?: OfferDef }>(from && to ? [paths.availabilityCheck(id), { from, to }] : null, {
    keepPreviousData: true,
  });
  const availableDates = new Set(dates ?? []);
  const offer = from && to && check ? offerInEuros(check.offer) : undefined;
  return { availableDates, offer };
}
