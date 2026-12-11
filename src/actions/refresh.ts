import { mutate } from 'swr';
import { paths } from '@/actions/paths';

export const refreshPages = (path: string) => mutate(key => Array.isArray(key) && key[0] === path);

export const refreshTrips = () => refreshPages(paths.userBookings);

export const refreshConversations = () => refreshPages(paths.conversations);

export const refreshListings = () => refreshPages(paths.businessSkippers);
