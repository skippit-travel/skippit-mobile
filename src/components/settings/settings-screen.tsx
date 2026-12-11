import type { ReactNode } from 'react';
import { ActivityIndicator } from 'react-native';
import { usePathname } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import AuthScreen from '@/components/auth/auth-screen';
import LogInPrompt from '@/components/auth/log-in-prompt';
import RequestFailed from '@/components/general/request-failed';
import useI18n from '@/i18n/use-i18n';
import { colors } from '@/styles/theme';
import type SettingsDef from '@/utils/shapes/settings-def';

type Props = { title: string; subtitle?: string; children: (settings: SettingsDef) => ReactNode };

const Settings = ({ children }: Pick<Props, 'children'>) => {
  const { data: settings, error, mutate } = useSWR<SettingsDef, Error>(paths.settingsPersonal, { keepPreviousData: true });
  if (settings) return children(settings);
  if (error) return <RequestFailed onRetry={() => mutate()} />;
  return <ActivityIndicator color={colors.primary} />;
};

const SettingsScreen = ({ title, subtitle, children }: Props) => {
  const { t } = useI18n();
  const pathname = usePathname();
  const { initialized, isAuthenticated, userId } = useAuthenticated();
  if (initialized && !isAuthenticated) return <LogInPrompt text={t('app.settings.signed.out')} redirect={pathname} />;
  return (
    <AuthScreen title={title} subtitle={subtitle}>
      {isAuthenticated ? <Settings key={userId}>{children}</Settings> : <ActivityIndicator color={colors.primary} />}
    </AuthScreen>
  );
};

export default SettingsScreen;
