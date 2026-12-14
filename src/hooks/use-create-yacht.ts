import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshYachts } from '@/actions/refresh';
import { refreshToken } from '@/auth/auth-store';
import useOwnerAction from '@/hooks/use-owner-action';
import type * as Api from '@/utils/shapes/api-types';

export default function useCreateYacht() {
  const { saving, errors, run } = useOwnerAction();
  return {
    creating: saving,
    errors,
    create: () =>
      run(async () => {
        const creation = api.post<Api.ListingRefResponse>(paths.ownerYachts);
        // the business role comes with the yacht and only a new access token carries it, and an answer that got lost may hide a draft
        const token = await creation.then(refreshToken, refreshToken);
        refreshYachts();
        const { id } = await creation;
        if (!token) throw new Error('No access token carries the business role yet');
        router.push({ pathname: '/business/yachts/[id]', params: { id: String(id) } });
      }),
  };
}
