import useSWR, { mutate } from 'swr';
import { paths } from '@/actions/paths';
import type BookingDef from '@/utils/shapes/booking-def';
import type PageDef from '@/utils/shapes/page-def';

export const refreshTrips = () => mutate(key => Array.isArray(key) && key[0] === paths.userBookings);

export default function useTripsPage(page: number, enabled = true) {
  return useSWR<PageDef<BookingDef>, Error>(enabled ? [paths.userBookings, { page }] : null);
}
