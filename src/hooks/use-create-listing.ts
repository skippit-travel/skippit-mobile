import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshListings } from '@/actions/refresh';
import { refreshToken } from '@/auth/auth-store';
import useSaving from '@/hooks/use-saving';

export default function useCreateListing() {
  const { saving, error, save } = useSaving();
  return {
    creating: saving,
    error,
    create: () =>
      save(async () => {
        const { id } = await api.post<{ id: number }>(paths.businessSkippers);
        // the business role came with the listing, and only a new access token carries it
        await refreshToken();
        refreshListings();
        router.push({ pathname: '/business/listings/[id]/setup', params: { id: String(id) } });
      }, 'app.listing.create.failed'),
  };
}
