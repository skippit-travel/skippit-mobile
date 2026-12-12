import { StyleSheet, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import AuthScreen from '@/components/auth/auth-screen';
import ListingScreen from '@/components/business/listing-screen';
import { Paragraph } from '@/components/general/typography';
import SettingsRow from '@/components/settings/settings-row';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { formatShortDate } from '@/utils/date';
import { phoneText } from '@/utils/listing';
import { placeLabel } from '@/utils/place';
import type ListingDef from '@/utils/shapes/listing-def';

const Profile = ({ id, listing }: { id: string; listing: ListingDef }) => {
  const { t } = useI18n();
  const missing = t('app.settings.missing');
  const {
    name,
    bio,
    languages,
    departureAreas,
    cruisingAreas,
    licenceTypes,
    qualifications,
    phone,
    birthday,
    galleryPhotos = [],
  } = listing;
  const edit = (field: string) => () => router.push({ pathname: '/business/listings/[id]/edit/[field]', params: { id, field } });
  const join = (labels: (string | undefined)[] = []) => labels.filter(Boolean).join(', ') || missing;
  return (
    <View>
      <SettingsRow
        label={t('business.listing.profile.edit.photos')}
        value={galleryPhotos.length ? t('app.listing.photos', { smart_count: galleryPhotos.length }) : missing}
        onPress={edit('photos')}
      />
      <SettingsRow label={t('business.listing.profile.edit.bio')} value={bio || missing} onPress={edit('bio')} />
      <SettingsRow
        label={t('business.listing.profile.edit.languages')}
        value={join(languages?.map(language => language.description))}
        onPress={edit('languages')}
      />
      <SettingsRow
        label={t('business.listing.profile.edit.departureAreas')}
        value={join(departureAreas?.map(placeLabel))}
        onPress={edit('departureAreas')}
      />
      <SettingsRow
        label={t('business.listing.profile.edit.cruisingAreas')}
        value={join(cruisingAreas?.map(placeLabel))}
        onPress={edit('cruisingAreas')}
      />
      <SettingsRow label={t('business.listing.profile.edit.phone')} value={phoneText(phone) || missing} onPress={edit('phone')} />
      <SettingsRow
        label={t('business.listing.profile.edit.birth')}
        value={birthday ? formatShortDate(birthday) : missing}
        onPress={edit('birth')}
      />
      <SettingsRow label={t('business.listing.profile.edit.name')} value={name ?? missing} />
      <SettingsRow label={t('business.listing.profile.edit.licenceTypes')} value={join(licenceTypes?.map(type => t(type)))} />
      <SettingsRow
        label={t('business.listing.profile.edit.qualifications')}
        value={join(qualifications?.map(({ qualification, other }) => qualification?.title ?? other))}
      />
      <Paragraph style={styles.support}>{t('app.listing.support')}</Paragraph>
    </View>
  );
};

export default function ListingProfileScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  return (
    <ListingScreen id={id}>
      {({ values }) => (
        <AuthScreen title={t('listing.crew.title')}>
          <Profile id={id} listing={values} />
        </AuthScreen>
      )}
    </ListingScreen>
  );
}

const styles = StyleSheet.create({ support: { marginTop: space(5) } });
