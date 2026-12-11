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
        const creation = api.post<Api.SkipperListingRefResponse>(paths.businessSkippers);
        // the business role comes with the listing and only a new access token carries it, and an answer that got lost may hide a listing
        const token = await creation.then(refreshToken, refreshToken);
        const { id } = await creation;
        if (!token) throw new Error('No access token carries the business role yet');
        refreshListings();
        router.push({ pathname: '/business/listings/[id]/setup', params: { id: String(id) } });
      }, 'app.listing.create.failed'),
  };
}
