import { ScrollView, StyleSheet } from 'react-native';
import { router } from 'expo-router';
import SettingsRow from '@/components/settings/settings-row';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';

export default function BusinessSettingsScreen() {
  const { t } = useI18n();
  return (
    <ScrollView contentContainerStyle={styles.screen}>
      <SettingsRow
        label={t('settings.companies.title')}
        value={t('settings.companies.description')}
        onPress={() => router.push('/business/companies')}
      />
      <SettingsRow
        label={t('settings.payout.title')}
        value={t('settings.payout.description')}
        onPress={() => router.push('/business/payouts')}
      />
      <SettingsRow
        label={t('settings.personal.security.title')}
        value={t('settings.personal.security.description')}
        onPress={() => router.push('/settings/personal')}
      />
    </ScrollView>
  );
}

const styles = StyleSheet.create({ screen: { paddingHorizontal: space(5) } });
