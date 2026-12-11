import { Image, StyleSheet, View } from 'react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import ListingSection from '@/components/business/listing-section';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import PhoneField from '@/components/general/phone-field';
import PhotoButtons from '@/components/general/photo-buttons';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import useCommons from '@/hooks/use-commons';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, radius } from '@/styles/theme';
import { formOf, photoFile } from '@/utils/photo';
import type CompanyDef from '@/utils/shapes/company-def';
import type ImageDef from '@/utils/shapes/image-def';

type Props = {
  listingId?: string;
  company?: CompanyDef;
  errorOf: (field: string) => string | undefined;
  onChange: (fields: CompanyDef) => void;
};

type TextKey =
  | 'registeredName'
  | 'brandName'
  | 'state'
  | 'city'
  | 'zip'
  | 'address'
  | 'address2'
  | 'email'
  | 'website'
  | 'vatCode'
  | 'vatNumber'
  | 'directorName';

const CompanyForm = ({ listingId, company = {}, errorOf, onChange }: Props) => {
  const { t } = useI18n();
  const { countries } = useCommons();
  const { saving, error, save } = useSaving();
  const { logo } = company;

  const textField = (field: TextKey) => (
    <TextField
      label={t(`listing.crew.company.${field}`)}
      value={company[field]}
      onChangeText={text => onChange({ [field]: text })}
      error={errorOf(field)}
      keyboardType={field === 'email' ? 'email-address' : field === 'website' ? 'url' : 'default'}
      autoCapitalize={field === 'email' || field === 'website' ? 'none' : 'words'}
    />
  );

  const onDeleteLogo = () =>
    save(async () => {
      await api.del(paths.companyLogo(company.id));
      onChange({ logo: undefined });
    }, 'upload.delete.failed');

  return (
    <View>
      <ListingSection title={t('listing.crew.company.name.title')} description={t('listing.crew.company.name.description')}>
        {textField('registeredName')}
        {textField('brandName')}
      </ListingSection>
      <ListingSection title={t('listing.crew.company.location.title')}>
        <SelectField
          label={t('listing.crew.company.country')}
          placeholder={t('listing.crew.company.country.select')}
          options={countries}
          value={company.country ? [company.country.id] : []}
          error={errorOf('country')}
          onChange={([id]) => onChange({ country: { id } })}
        />
        {textField('state')}
        {textField('city')}
        {textField('zip')}
        {textField('address')}
        {textField('address2')}
      </ListingSection>
      <ListingSection title={t('listing.crew.company.contact.title')}>
        <PhoneField
          label={t('listing.crew.company.phone')}
          value={company.phone}
          error={errorOf('phone')}
          onChange={phone => onChange({ phone })}
        />
        {textField('email')}
        {textField('website')}
      </ListingSection>
      <ListingSection title={t('listing.crew.company.vat.title')}>
        {textField('vatCode')}
        {textField('vatNumber')}
      </ListingSection>
      <ListingSection title={t('listing.crew.company.directorName.title')}>{textField('directorName')}</ListingSection>
      <ListingSection title={t('listing.crew.company.logo.title')}>
        {logo && (
          <Image
            accessible
            accessibilityLabel={t('listing.crew.company.logo.title')}
            source={{ uri: logo.medium ?? logo.original }}
            resizeMode="contain"
            style={styles.logo}
          />
        )}
        <PhotoButtons
          subject={t('listing.crew.company.logo.title')}
          disabled={saving}
          onPick={async asset => {
            const file = await photoFile(asset);
            if (company.id) {
              onChange({ logo: await api.post<ImageDef>(paths.companyLogo(company.id), formOf({ file, meta: '{}' })) });
              return;
            }
            const created = await api.post<CompanyDef>(
              paths.companyLogo(),
              formOf({ file, meta: '{}', ...(listingId && { crewId: listingId }) })
            );
            onChange({ id: created.id, status: created.status, logo: created.logo });
          }}
        />
        {logo && <Button variant="outline" label={t('app.photo.delete')} onPress={onDeleteLogo} disabled={saving} />}
        <Alert tone="error" messages={error ? [t(error)] : []} />
      </ListingSection>
    </View>
  );
};

export default CompanyForm;

const styles = StyleSheet.create({
  logo: { height: 120, borderRadius: radius.control, backgroundColor: colors.tint },
});
