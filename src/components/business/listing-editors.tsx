import { useState, type ComponentType, type ReactNode } from 'react';
import { View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import ListingGallery from '@/components/business/listing-gallery';
import Alert from '@/components/general/alert';
import BirthdayField from '@/components/general/birthday-field';
import Button from '@/components/general/button';
import PhoneField from '@/components/general/phone-field';
import PlacesField from '@/components/general/places-field';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import useCommons from '@/hooks/use-commons';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { idsOf, toIds } from '@/utils/listing';
import type ListingDef from '@/utils/shapes/listing-def';

type Props = { id: string; listing: ListingDef; reload: () => Promise<unknown> };

type FieldEditorProps = Pick<Props, 'reload'> & {
  title: string;
  subtitle: string;
  path: string;
  body: Record<string, unknown>;
  missing?: string | false;
  refused?: string;
  children: (error?: string) => ReactNode;
};

const FieldEditor = ({ title, subtitle, path, body, missing, refused, reload, children }: FieldEditorProps) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const { saving, error, save } = useSaving();
  const [submitted, setSubmitted] = useState(false);
  const failure = (err: unknown) => (refused && err instanceof ApiError && err.status === 400 ? refused : 'settings.personal.save.failed');

  function onSave() {
    setSubmitted(true);
    if (missing) return;
    save(async () => {
      await api.put(path, body);
      await reload();
      if (navigation.isFocused()) router.back();
    }, failure);
  }

  return (
    <AuthScreen title={title} subtitle={subtitle}>
      <View style={authStyles.form}>
        {children(submitted && missing ? missing : undefined)}
        <Alert tone="error" messages={error ? [t(error)] : []} />
        <Button label={t('settings.save')} onPress={onSave} disabled={saving} />
      </View>
    </AuthScreen>
  );
};

const PhotosEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  return (
    <AuthScreen title={t('listing.crew.profile.gallery.title')} subtitle={t('listing.crew.profile.gallery.description')}>
      <ListingGallery id={id} photos={listing.galleryPhotos} onChange={reload} />
    </AuthScreen>
  );
};

const BioEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const [bio, setBio] = useState(listing.bio ?? '');
  return (
    <FieldEditor
      title={t('listing.crew.profile.bio.title')}
      subtitle={t('listing.crew.profile.bio.description')}
      path={paths.businessSkipperBio(id)}
      body={{ bio }}
      missing={!bio.trim() && 'listing.crew.STEP_2.bio.null'}
      reload={reload}
    >
      {error => (
        <TextField
          multiline
          label={t('business.listing.profile.edit.bio')}
          value={bio}
          onChangeText={setBio}
          error={error}
          autoCapitalize="sentences"
          maxLength={1500}
        />
      )}
    </FieldEditor>
  );
};

const LanguagesEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const { languages } = useCommons();
  const [ids, setIds] = useState(idsOf(listing.languages));
  return (
    <FieldEditor
      title={t('listing.crew.personal.language.title')}
      subtitle={t('listing.crew.personal.language.description')}
      path={paths.businessSkipperLanguages(id)}
      body={{ languages: toIds(ids) }}
      missing={!ids.length && 'listing.crew.STEP_1.languages.null'}
      reload={reload}
    >
      {error => (
        <SelectField
          multiple
          label={t('listing.crew.personal.language.select')}
          options={languages}
          value={ids}
          onChange={setIds}
          error={error}
        />
      )}
    </FieldEditor>
  );
};

const DepartureAreasEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const [areas, setAreas] = useState(listing.departureAreas ?? []);
  return (
    <FieldEditor
      title={t('listing.crew.profile.departure-areas.title')}
      subtitle={t('listing.crew.profile.departure-areas.description')}
      path={paths.businessSkipperDepartureAreas(id)}
      body={{ areas: areas.map(area => area.ref) }}
      missing={!areas.length && 'listing.crew.STEP_2.departureAreas.null'}
      reload={reload}
    >
      {error => (
        <PlacesField
          label={t('business.listing.profile.edit.departureAreas')}
          addLabel={t('listing.crew.profile.departure-areas.add')}
          value={areas}
          onChange={setAreas}
          error={error}
        />
      )}
    </FieldEditor>
  );
};

const CruisingAreasEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const [areas, setAreas] = useState(listing.cruisingAreas ?? []);
  return (
    <FieldEditor
      title={t('listing.crew.profile.cruising-areas.title')}
      subtitle={t('listing.crew.profile.cruising-areas.description')}
      path={paths.businessSkipperCruisingAreas(id)}
      body={{ areas: areas.map(area => area.ref) }}
      reload={reload}
    >
      {() => (
        <PlacesField
          label={t('business.listing.profile.edit.cruisingAreas')}
          addLabel={t('listing.crew.profile.cruising-areas.add')}
          value={areas}
          onChange={setAreas}
        />
      )}
    </FieldEditor>
  );
};

const PhoneEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const [phone, setPhone] = useState(listing.phone);
  return (
    <FieldEditor
      title={t('listing.crew.personal.phone.title')}
      subtitle={t('listing.crew.personal.phone.description')}
      path={paths.businessSkipperPhone(id)}
      body={{ phone }}
      missing={!phone?.rawValue && 'listing.crew.STEP_1.phone.null'}
      refused="listing.crew.STEP_1.phone.invalid"
      reload={reload}
    >
      {error => <PhoneField label={t('business.listing.profile.edit.phone')} value={phone} onChange={setPhone} error={error} />}
    </FieldEditor>
  );
};

const BirthEditor = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const [birthday, setBirthday] = useState(listing.birthday);
  return (
    <FieldEditor
      title={t('listing.crew.personal.dob.title')}
      subtitle={t('listing.crew.personal.dob.description')}
      path={paths.businessSkipperBirth(id)}
      body={{ birthday }}
      missing={!birthday && 'listing.crew.STEP_1.birthday.null'}
      refused="listing.crew.STEP_1.birthday.not.adult"
      reload={reload}
    >
      {error => <BirthdayField value={birthday} onChange={setBirthday} error={error} />}
    </FieldEditor>
  );
};

export const editors: Partial<Record<string, ComponentType<Props>>> = {
  photos: PhotosEditor,
  bio: BioEditor,
  languages: LanguagesEditor,
  departureAreas: DepartureAreasEditor,
  cruisingAreas: CruisingAreasEditor,
  phone: PhoneEditor,
  birth: BirthEditor,
};
