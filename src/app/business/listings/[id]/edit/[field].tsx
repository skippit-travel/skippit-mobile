import { Redirect, useLocalSearchParams } from 'expo-router';
import ListingScreen from '@/components/business/listing-screen';
import { editors } from '@/components/business/listing-editors';

export default function EditListingScreen() {
  const { id, field } = useLocalSearchParams<{ id: string; field: string }>();
  const Editor = editors[field];
  if (!Editor) return <Redirect href={{ pathname: '/business/listings/[id]', params: { id } }} />;
  return <ListingScreen id={id}>{({ values }, reload) => <Editor id={id} listing={values} reload={reload} />}</ListingScreen>;
}
