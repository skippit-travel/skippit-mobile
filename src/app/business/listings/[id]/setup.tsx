import { Redirect, useLocalSearchParams } from 'expo-router';
import ListingScreen from '@/components/business/listing-screen';
import SetupForm from '@/components/business/setup/setup-form';

export default function SetupScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return (
    <ListingScreen id={id}>
      {(listing, reload) =>
        listing.values.status === 'DRAFT' ? (
          <SetupForm id={id} listing={listing} reload={reload} />
        ) : (
          <Redirect href={{ pathname: '/business/listings/[id]/availability', params: { id } }} />
        )
      }
    </ListingScreen>
  );
}
