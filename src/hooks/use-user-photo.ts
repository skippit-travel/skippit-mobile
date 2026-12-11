import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshListings } from '@/actions/refresh';
import { useAuthenticated } from '@/auth/auth-store';
import type ImageDef from '@/utils/shapes/image-def';

type NoPhoto = { original?: undefined };

export default function useUserPhoto() {
  const { isAuthenticated } = useAuthenticated();
  const { data, mutate } = useSWR<ImageDef | NoPhoto>(isAuthenticated ? paths.settingsImage : null);
  return {
    photo: data?.original ? data : undefined,
    reload: () => {
      refreshListings();
      return mutate(api.get<ImageDef | NoPhoto>(paths.settingsImage), { revalidate: false });
    },
  };
}
