import { mutate } from 'swr';
import { paths } from '@/actions/paths';

const isConversation = (key: unknown) => typeof key === 'string' && /^\/api\/conversations\/[^/]+$/.test(key);

export const refreshPages = (path: string) => mutate(key => Array.isArray(key) && key[0] === path);

export const refreshTrips = () => refreshPages(paths.userBookings);

export const refreshBooking = (id: string) =>
  Promise.all([
    mutate(paths.booking(id)),
    mutate(paths.businessBooking(id)),
    mutate(isConversation),
    refreshTrips(),
    refreshPages(paths.businessBookings),
  ]);

export const refreshTrip = (booking: { id: number; companion?: { id: number } | null }) =>
  Promise.all([refreshBooking(String(booking.id)), booking.companion && refreshBooking(String(booking.companion.id))]);

export const refreshConversations = () => refreshPages(paths.conversations);

export const refreshListings = () => refreshPages(paths.businessSkippers);

export const refreshCompanies = () => mutate(key => typeof key === 'string' && key.startsWith(paths.companies));
