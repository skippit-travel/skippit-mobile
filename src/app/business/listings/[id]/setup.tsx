import { useLocalSearchParams } from 'expo-router';
import ListingScreen from '@/components/business/listing-screen';
import SetupForm from '@/components/business/setup/setup-form';

export default function SetupScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <ListingScreen id={id}>{(listing, reload) => <SetupForm id={id} listing={listing} reload={reload} />}</ListingScreen>;
}
