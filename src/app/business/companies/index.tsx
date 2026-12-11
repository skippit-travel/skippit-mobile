import { router } from 'expo-router';
import { paths } from '@/actions/paths';
import SettingsList from '@/components/business/settings-list';
import useI18n from '@/i18n/use-i18n';
import type CompanyDef from '@/utils/shapes/company-def';

export default function CompaniesScreen() {
  const { t } = useI18n();
  return (
    <SettingsList<CompanyDef & { id: number }>
      title={t('settings.companies.title')}
      path={paths.companies}
      nameOf={({ id, registeredName }) => registeredName || t('settings.company.fallback', { id })}
      empty={t('settings.companies.empty')}
      addLabel={t('settings.company.add')}
      onAdd={() => router.push('/business/companies/add')}
      onOpen={({ id }) => router.push({ pathname: '/business/companies/[id]', params: { id: String(id) } })}
    />
  );
}
