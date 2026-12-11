import { View } from 'react-native';
import ListingSection from '@/components/business/listing-section';
import type { StepProps } from '@/components/business/setup/step-props';
import BirthdayField from '@/components/general/birthday-field';
import PhoneField from '@/components/general/phone-field';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import useCommons from '@/hooks/use-commons';
import useI18n from '@/i18n/use-i18n';
import { idsOf, toIds } from '@/utils/listing';

const PersonalStep = ({ values, errorOf, change }: StepProps) => {
  const { t } = useI18n();
  const { languages } = useCommons();
  const { firstName, lastName } = values;
  const displayName = [firstName, lastName && `${lastName.slice(0, 1)}.`].filter(Boolean).join(' ');
  return (
    <View>
      <ListingSection title={t('listing.crew.personal.name.title')} description={t('listing.crew.personal.name.description')}>
        <TextField
          label={t('listing.crew.personal.first.name')}
          value={firstName}
          onChangeText={text => change({ firstName: text })}
          error={errorOf('firstName')}
          autoCapitalize="words"
          autoComplete="given-name"
        />
        <TextField
          label={t('listing.crew.personal.last.name')}
          value={lastName}
          onChangeText={text => change({ lastName: text })}
          error={errorOf('lastName')}
          autoCapitalize="words"
          autoComplete="family-name"
        />
        {displayName !== '' && <Paragraph>{`${t('listing.crew.personal.displayName')} ${displayName}`}</Paragraph>}
      </ListingSection>
      <ListingSection title={t('listing.crew.personal.dob.title')} description={t('listing.crew.personal.dob.description')}>
        <BirthdayField value={values.birthday} error={errorOf('birthday')} onChange={birthday => change({ birthday })} />
      </ListingSection>
      <ListingSection title={t('listing.crew.personal.phone.title')} description={t('listing.crew.personal.phone.description')}>
        <PhoneField
          label={t('business.listing.profile.edit.phone')}
          value={values.phone}
          error={errorOf('phone')}
          onChange={phone => change({ phone })}
        />
      </ListingSection>
      <ListingSection title={t('listing.crew.personal.language.title')} description={t('listing.crew.personal.language.description')}>
        <SelectField
          multiple
          label={t('listing.crew.personal.language.select')}
          options={languages}
          value={idsOf(values.languages)}
          error={errorOf('languages')}
          onChange={ids => change({ languages: toIds(ids) })}
        />
      </ListingSection>
    </View>
  );
};

export default PersonalStep;
