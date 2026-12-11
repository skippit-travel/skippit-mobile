import { router } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import SettingsList from '@/components/business/settings-list';
import useI18n from '@/i18n/use-i18n';
import type * as Api from '@/utils/shapes/api-types';

export default function PayoutsScreen() {
  const { t } = useI18n();
  const { data: accounts, error, mutate } = useSWR<Api.PayoutOptionResponse[], Error>(paths.settingsPayouts);
  return (
    <SettingsList
      title={t('settings.payout.title')}
      items={accounts}
      failed={!!error}
      reload={mutate}
      path={paths.settingsPayouts}
      nameOf={({ bankName }) => bankName}
      empty={t('settings.payout.empty')}
      addLabel={t('settings.payout.options.add')}
      onAdd={() => router.push('/business/payouts/add')}
    />
  );
}
