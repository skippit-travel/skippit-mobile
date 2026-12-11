import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshListings } from '@/actions/refresh';
import { refreshToken } from '@/auth/auth-store';
import useSaving from '@/hooks/use-saving';
import type * as Api from '@/utils/shapes/api-types';

export default function useCreateListing() {
  const { saving, error, save } = useSaving();
  return {
    creating: saving,
    error,
    create: () =>
      save(async () => {
        // the business role comes with the listing and only a new access token carries it, and an answer that got lost may hide a listing
        const { id } = await api.post<Api.SkipperListingRefResponse>(paths.businessSkippers).finally(refreshToken);
        refreshListings();
        router.push({ pathname: '/business/listings/[id]/setup', params: { id: String(id) } });
      }, 'app.listing.create.failed'),
  };
}
