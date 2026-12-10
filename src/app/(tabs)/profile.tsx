import { useState } from 'react';
import { ActivityIndicator, Alert as NativeAlert, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { logout, useAuthenticated } from '@/auth/auth-store';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type SettingsDef from '@/utils/shapes/settings-def';

export default function ProfileScreen() {
  const { t } = useI18n();
  const { initialized, isAuthenticated } = useAuthenticated();
  const { data: settings, error, mutate } = useSWR<SettingsDef, Error>(isAuthenticated ? paths.settingsPersonal : null);
  const [loggingOut, setLoggingOut] = useState(false);

  async function onLogout() {
    setLoggingOut(true);
    try {
      await logout();
    } catch {
      NativeAlert.alert(t('header.user.menu.logout'), t('header.logout.revoke.failed'));
    } finally {
      setLoggingOut(false);
    }
  }

  if (!initialized) return <ActivityIndicator style={styles.loading} color={colors.primary} />;

  if (!isAuthenticated) {
    return (
      <ScrollView contentContainerStyle={styles.screen}>
        <Paragraph>{t('app.profile.signed.out')}</Paragraph>
        <View style={styles.actions}>
          <Button label={t('header.login')} onPress={() => router.push('/auth/login')} />
          <Button variant="outline" label={t('header.register')} onPress={() => router.push('/auth/register/user')} />
          <Button variant="outline" label={t('header.become.skipper')} onPress={() => router.push('/auth/register/skipper')} />
        </View>
      </ScrollView>
    );
  }

  return (
    <ScrollView contentContainerStyle={styles.screen}>
      {settings && (
        <View style={styles.account}>
          <Heading>{`${settings.firstName ?? ''} ${settings.lastName ?? ''}`.trim()}</Heading>
          <Text style={styles.email}>{settings.email}</Text>
        </View>
      )}
      {!settings && error && (
        <View style={styles.account}>
          <Paragraph>{t('app.request.failed')}</Paragraph>
          <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
        </View>
      )}
      {!settings && !error && <ActivityIndicator color={colors.primary} />}
      <View style={styles.actions}>
        <Button variant="outline" label={t('settings.change.password')} onPress={() => router.push('/settings/password')} />
        <Button label={t('header.user.menu.logout')} onPress={onLogout} disabled={loggingOut} />
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { gap: space(6), padding: space(5) },
  account: { gap: space(1), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  email: { fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  actions: { gap: space(3) },
});
