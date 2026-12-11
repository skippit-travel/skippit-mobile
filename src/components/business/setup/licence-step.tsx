import { View } from 'react-native';
import { mutate } from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import ListingQualifications from '@/components/business/listing-qualifications';
import ListingSection from '@/components/business/listing-section';
import type { StepProps } from '@/components/business/setup/step-props';
import CheckboxField from '@/components/general/checkbox-field';
import useCommons from '@/hooks/use-commons';
import useI18n from '@/i18n/use-i18n';
import { licenceTypes } from '@/utils/search';
import type { ListingResponse, QualificationAssocDef } from '@/utils/shapes/listing-def';

const LicenceStep = ({ id, values, errorOf, change }: StepProps) => {
  const { t } = useI18n();
  const { qualifications: options } = useCommons();
  const chosen = values.licenceTypes ?? [];

  const store = (qualifications: QualificationAssocDef[] = []) =>
    mutate<ListingResponse>(paths.businessSkipper(id), listing => listing && { ...listing, values: { ...listing.values, qualifications } });

  async function onRemove(qualificationId: number) {
    await api.del(paths.businessSkipperQualification(id, qualificationId));
    await store(values.qualifications?.filter(held => held.id !== qualificationId));
  }

  return (
    <View>
      <ListingSection
        title={t('listing.crew.licence.type.title')}
        description={t('listing.crew.licence.type.description')}
        error={errorOf('licenceTypes')}
      >
        {licenceTypes.map(type => (
          <CheckboxField
            key={type}
            label={t(type)}
            checked={chosen.includes(type)}
            onChange={checked => change({ licenceTypes: checked ? [...chosen, type] : chosen.filter(item => item !== type) })}
          />
        ))}
      </ListingSection>
      <ListingSection
        title={t('listing.crew.licence.qualifications.title')}
        description={t('listing.crew.licence.qualifications.description')}
        error={errorOf('qualifications')}
      >
        <ListingQualifications id={id} qualifications={values.qualifications} options={options} onAdded={store} onRemove={onRemove} />
      </ListingSection>
    </View>
  );
};

export default LicenceStep;
