import { View } from 'react-native';
import { router } from 'expo-router';
import SettingsRow from '@/components/settings/settings-row';
import SettingsScreen from '@/components/settings/settings-screen';
import UserPhoto from '@/components/settings/user-photo';
import useI18n from '@/i18n/use-i18n';
import { formatShortDate } from '@/utils/date';

export default function PersonalSettingsScreen() {
  const { t } = useI18n();
  return (
    <SettingsScreen title={t('settings.personal.security.title')}>
      {({ firstName, lastName, email, passwordLastChanged }) => {
        const name = [firstName, lastName].filter(Boolean).join(' ');
        return (
          <View>
            <UserPhoto name={name} />
            <SettingsRow
              label={t('settings.name')}
              value={name || t('app.settings.missing')}
              onPress={() => router.push('/settings/name')}
            />
            <SettingsRow
              label={t('settings.email')}
              value={email ?? t('app.settings.missing')}
              onPress={() => router.push('/settings/email')}
            />
            <SettingsRow
              label={t('settings.change.password')}
              value={passwordLastChanged && t('settings.change.password.last', { date: formatShortDate(passwordLastChanged) })}
              onPress={() => router.push('/settings/password')}
            />
            <SettingsRow label={t('app.account.delete')} onPress={() => router.push('/settings/delete')} />
          </View>
        );
      }}
    </SettingsScreen>
  );
}
