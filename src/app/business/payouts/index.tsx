import { router } from 'expo-router';
import { paths } from '@/actions/paths';
import SettingsList from '@/components/business/settings-list';
import useI18n from '@/i18n/use-i18n';

export default function PayoutsScreen() {
  const { t } = useI18n();
  return (
    <SettingsList<{ id: number; bankName: string }>
      title={t('settings.payout.title')}
      path={paths.settingsPayouts}
      nameOf={({ bankName }) => bankName}
      empty={t('settings.payout.empty')}
      addLabel={t('settings.payout.options.add')}
      onAdd={() => router.push('/business/payouts/add')}
    />
  );
}
