import { router } from 'expo-router';
import { paths } from '@/actions/paths';
import SettingsList from '@/components/business/settings-list';
import useCompanies from '@/hooks/use-companies';
import useI18n from '@/i18n/use-i18n';

export default function CompaniesScreen() {
  const { t } = useI18n();
  const { companies, error, mutate } = useCompanies();
  return (
    <SettingsList
      title={t('settings.companies.title')}
      items={companies}
      failed={!!error}
      reload={mutate}
      path={paths.companies}
      nameOf={({ id, registeredName }) => registeredName || t('settings.company.fallback', { id })}
      empty={t('settings.companies.empty')}
      addLabel={t('settings.company.add')}
      onAdd={() => router.push('/business/companies/add')}
      onOpen={({ id }) => router.push({ pathname: '/business/companies/[id]', params: { id: String(id) } })}
    />
  );
}
