import { useState } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { socialLogin, socialProviders, type SocialProvider } from '@/auth/social-login';
import SocialButton from '@/components/auth/social-button';
import Alert from '@/components/general/alert';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { leaveAuth } from '@/utils/leave-auth';
import type SettingsDef from '@/utils/shapes/settings-def';

type Props = { roles: string[]; redirect?: string };

const providerNames: Record<SocialProvider, string> = { google: 'Google', facebook: 'Facebook', apple: 'Apple' };

const isNameMissing = () =>
  api.get<SettingsDef>(paths.settingsPersonal).then(
    settings => !settings.firstName,
    () => false
  );

const SocialLogin = ({ roles, redirect }: Props) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string>();

  async function onPress(provider: SocialProvider) {
    setError(undefined);
    setPending(true);
    try {
      if (!(await socialLogin(provider, roles))) return;
      const nameMissing = await isNameMissing();
      if (!navigation.isFocused()) return;
      leaveAuth(redirect);
      if (nameMissing) router.push('/settings/name');
    } catch (err) {
      const inactive = err instanceof ApiError && err.status === 403;
      setError(t(inactive ? 'app.auth.social.inactive' : 'auth.social.failed.login', { provider: providerNames[provider] }));
    } finally {
      setPending(false);
    }
  }

  if (!socialProviders.length) return null;

  return (
    <View style={styles.block}>
      <View style={styles.divider}>
        <View style={styles.line} />
        <Text style={styles.or}>{t('SocialDivider.or')}</Text>
        <View style={styles.line} />
      </View>
      <Alert tone="error" messages={error ? [error] : []} />
      {socialProviders.map(provider => (
        <SocialButton key={provider} provider={provider} onPress={() => onPress(provider)} disabled={pending} />
      ))}
    </View>
  );
};

export default SocialLogin;

const styles = StyleSheet.create({
  block: { gap: space(3), marginTop: space(6) },
  divider: { flexDirection: 'row', alignItems: 'center', gap: space(4), marginBottom: space(3) },
  line: { flex: 1, height: 1, backgroundColor: colors.line },
  or: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
