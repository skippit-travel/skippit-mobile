import { StyleSheet } from 'react-native';
import { paths } from '@/actions/paths';
import { refreshYachts } from '@/actions/refresh';
import ListingCard from '@/components/business/listing-card';
import OwnerYachts from '@/components/business/yachts/owner-yachts';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import PagedList from '@/components/general/paged-list';
import { Paragraph } from '@/components/general/typography';
import useCreateListing from '@/hooks/use-create-listing';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import type { ListingTeaserDef } from '@/utils/shapes/listing-def';

const NoListings = () => {
  const { t } = useI18n();
  const { create, creating, error } = useCreateListing();
  return (
    <>
      <Paragraph>{t('business.listings.empty')}</Paragraph>
      <Alert tone="error" messages={error ? [t(error)] : []} />
      <Button label={t('app.listing.create')} onPress={create} disabled={creating} />
    </>
  );
};

export default function ListingsScreen() {
  return (
    <PagedList<ListingTeaserDef>
      path={paths.businessSkippers}
      renderItem={listing => <ListingCard key={listing.id} listing={listing} />}
      header={<OwnerYachts />}
      onRefresh={refreshYachts}
      empty={<NoListings />}
      listStyle={styles.list}
    />
  );
}

const styles = StyleSheet.create({ list: { padding: space(5) } });
