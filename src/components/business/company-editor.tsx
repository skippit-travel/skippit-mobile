import { useState } from 'react';
import { View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshCompanies } from '@/actions/refresh';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import CompanyForm from '@/components/business/company-form';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import type CompanyDef from '@/utils/shapes/company-def';

const missingFields = ({
  registeredName,
  brandName,
  country,
  city,
  zip,
  address,
  phone,
  email,
  vatCode,
  vatNumber,
  directorName,
}: CompanyDef) =>
  Object.entries({
    registeredName,
    brandName,
    country,
    city,
    zip,
    address,
    phone: phone?.dialCode !== '' && phone?.rawValue,
    email,
    vatCode,
    vatNumber,
    directorName,
  })
    .filter(([, value]) => !value)
    .map(([field]) => field);

const CompanyEditor = ({ stored = {} }: { stored?: CompanyDef }) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const { saving, error, save } = useSaving();
  const [changes, setChanges] = useState<CompanyDef>({});
  const [submitted, setSubmitted] = useState(false);
  const company = { ...stored, ...changes };
  const missing = missingFields(company);

  function onChange(fields: CompanyDef) {
    setChanges(latest => ({ ...latest, ...fields }));
    if ('logo' in fields) refreshCompanies();
  }

  async function onSave() {
    setSubmitted(true);
    if (missing.length) return;
    const saved = await save(async () => {
      await (company.id ? api.put(paths.companies, company) : api.post(paths.companies, company));
      await refreshCompanies();
    }, 'settings.company.save.failed');
    if (saved && navigation.isFocused()) router.dismissTo('/business/companies');
  }

  return (
    <AuthScreen title={stored.id ? stored.registeredName || t('settings.companies.title') : t('settings.company.add')}>
      <CompanyForm
        company={company}
        saving={saving}
        save={save}
        errorOf={field => (submitted && missing.includes(field) ? `settings.company.${field}.required` : undefined)}
        onChange={onChange}
      />
      <View style={authStyles.form}>
        <Alert tone="error" messages={error ? [t(error)] : []} />
        <Button label={t('settings.save')} onPress={onSave} disabled={saving} />
      </View>
    </AuthScreen>
  );
};

export default CompanyEditor;
