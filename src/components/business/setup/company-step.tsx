import { ActivityIndicator, StyleSheet, View } from 'react-native';
import CompanyForm from '@/components/business/company-form';
import ListingSection from '@/components/business/listing-section';
import type { StepProps } from '@/components/business/setup/step-props';
import Button from '@/components/general/button';
import RequestFailed from '@/components/general/request-failed';
import SelectField from '@/components/general/select-field';
import FactList from '@/components/product/fact-list';
import useCompanies from '@/hooks/use-companies';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';
import { phoneText } from '@/utils/listing';

const CompanyStep = ({ id, values: { company }, saving, save, errorOf, change, changeCompany }: StepProps) => {
  const { t } = useI18n();
  const { companies, error, mutate } = useCompanies();
  if (!companies && error) return <RequestFailed onRetry={() => mutate()} style={styles.step} />;
  if (!companies) return <ActivityIndicator color={colors.primary} style={styles.step} />;

  const approved = company?.status === 'ACTIVE';
  const isNew = company !== undefined && !company.id;
  const editable = !companies.length || isNew || company?.status === 'DRAFT';
  const others = companies.some(({ id: other, status }) => status === 'ACTIVE' || other !== company?.id);

  return (
    <View style={styles.step}>
      {others && (
        <SelectField
          label={t('listing.crew.company')}
          placeholder={t('listing.crew.company.select')}
          options={companies.map(({ id: value, brandName, registeredName }) => ({
            value,
            label: brandName || registeredName || t('settings.company.fallback', { id: value }),
          }))}
          value={company?.id ? [company.id] : []}
          error={errorOf('company')}
          onChange={([chosen]) => change({ company: companies.find(item => item.id === chosen) })}
        />
      )}
      {others && !isNew && (
        <Button variant="outline" label={t('listing.crew.company.new.button')} onPress={() => change({ company: {} })} />
      )}
      {editable && (
        <CompanyForm
          key={company?.id}
          listingId={id}
          company={company}
          saving={saving}
          save={save}
          errorOf={field => errorOf(`company.${field}`)}
          onChange={changeCompany}
        />
      )}
      {approved && (
        <ListingSection title={t('CrewListingCompanyPreview.title')}>
          <FactList
            facts={[
              { label: t('CrewListingCompanyPreview.registeredName'), value: company.registeredName },
              { label: t('CrewListingCompanyPreview.brandName'), value: company.brandName },
              { label: t('CrewListingCompanyPreview.country'), value: company.country?.name },
              { label: t('CrewListingCompanyPreview.city'), value: company.city },
              { label: t('CrewListingCompanyPreview.state'), value: company.state },
              { label: t('CrewListingCompanyPreview.zip'), value: company.zip },
              { label: t('CrewListingCompanyPreview.address'), value: company.address },
              { label: t('CrewListingCompanyPreview.phone'), value: phoneText(company.phone) },
              { label: t('CrewListingCompanyPreview.email'), value: company.email },
              { label: t('CrewListingCompanyPreview.vatCode'), value: company.vatCode },
              { label: t('CrewListingCompanyPreview.vatNumber'), value: company.vatNumber },
              { label: t('CrewListingCompanyPreview.directorName'), value: company.directorName },
            ]}
          />
        </ListingSection>
      )}
    </View>
  );
};

export default CompanyStep;

const styles = StyleSheet.create({ step: { gap: space(5) } });
