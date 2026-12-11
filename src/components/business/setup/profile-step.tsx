import { View } from 'react-native';
import ListingGallery from '@/components/business/listing-gallery';
import ListingSection from '@/components/business/listing-section';
import type { StepProps } from '@/components/business/setup/step-props';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import UserPhoto from '@/components/settings/user-photo';
import useCommons from '@/hooks/use-commons';
import useUserPhoto from '@/hooks/use-user-photo';
import useI18n from '@/i18n/use-i18n';
import { idsOf, toIds } from '@/utils/listing';

const ProfileStep = ({ id, values, errorOf, change, reload }: StepProps) => {
  const { t } = useI18n();
  const { photo } = useUserPhoto();
  const { regions, areaGroups } = useCommons();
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
      <ListingSection title={t('listing.crew.profile.regions.title')} description={t('listing.crew.profile.regions.description')}>
        <SelectField
          multiple
          label={t('listing.crew.profile.regions.select')}
          options={regions}
          value={idsOf(values.regions)}
          error={errorOf('regions')}
          onChange={ids => change({ regions: toIds(ids) })}
        />
      </ListingSection>
      <ListingSection title={t('listing.crew.profile.working-area.title')} description={t('listing.crew.profile.working-area.description')}>
        <SelectField
          multiple
          label={t('listing.crew.profile.working-area.select')}
          options={areaGroups}
          value={idsOf(values.areaGroups)}
          onChange={ids => change({ areaGroups: toIds(ids) })}
        />
      </ListingSection>
    </View>
  );
};

export default ProfileStep;
