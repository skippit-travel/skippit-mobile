import { View } from 'react-native';
import ListingGallery from '@/components/business/listing-gallery';
import ListingSection from '@/components/business/listing-section';
import type { StepProps } from '@/components/business/setup/step-props';
import PlacesField from '@/components/general/places-field';
import TextField from '@/components/general/text-field';
import UserPhoto from '@/components/settings/user-photo';
import useUserPhoto from '@/hooks/use-user-photo';
import useI18n from '@/i18n/use-i18n';

const ProfileStep = ({ id, values, errorOf, change, reload }: StepProps) => {
  const { t } = useI18n();
  const { photo } = useUserPhoto();
  return (
    <View>
      <ListingSection
        title={t('listing.crew.profile.image.title')}
        description={t('listing.crew.profile.image.description')}
        error={photo ? undefined : errorOf('userPhoto')}
      >
        <UserPhoto name={values.firstName} />
      </ListingSection>
      <ListingSection title={t('listing.crew.profile.bio.title')} description={t('listing.crew.profile.bio.description')}>
        <TextField
          multiline
          label={t('business.listing.profile.edit.bio')}
          placeholder={t('business.listing.profile.basics.bio.placeholder')}
          value={values.bio}
          onChangeText={bio => change({ bio })}
          error={errorOf('bio')}
          autoCapitalize="sentences"
          maxLength={1500}
        />
      </ListingSection>
      <ListingSection
        title={t('listing.crew.profile.gallery.title')}
        description={t('listing.crew.profile.gallery.description')}
        error={errorOf('galleryPhotos')}
      >
        <ListingGallery id={id} photos={values.galleryPhotos} onChange={reload} />
      </ListingSection>
      <ListingSection
        title={t('listing.crew.profile.departure-areas.title')}
        description={t('listing.crew.profile.departure-areas.description')}
      >
        <PlacesField
          label={t('business.listing.profile.edit.departureAreas')}
          addLabel={t('listing.crew.profile.departure-areas.add')}
          value={values.departureAreas ?? []}
          error={errorOf('departureAreas')}
          onChange={departureAreas => change({ departureAreas })}
        />
      </ListingSection>
      <ListingSection
        title={t('listing.crew.profile.cruising-areas.title')}
        description={t('listing.crew.profile.cruising-areas.description')}
      >
        <PlacesField
          label={t('business.listing.profile.edit.cruisingAreas')}
          addLabel={t('listing.crew.profile.cruising-areas.add')}
          value={values.cruisingAreas ?? []}
          onChange={cruisingAreas => change({ cruisingAreas })}
        />
      </ListingSection>
    </View>
  );
};

export default ProfileStep;
