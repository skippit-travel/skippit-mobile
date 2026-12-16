import { useState } from 'react';
import { ActivityIndicator, Alert as NativeAlert, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { logout, useAuthenticated } from '@/auth/auth-store';
import Alert from '@/components/general/alert';
import Avatar from '@/components/general/avatar';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import AppVersion from '@/components/settings/app-version';
import LegalLinks from '@/components/settings/legal-links';
import useCreateListing from '@/hooks/use-create-listing';
import useCreateYacht from '@/hooks/use-create-yacht';
import useUserPhoto from '@/hooks/use-user-photo';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type SettingsDef from '@/utils/shapes/settings-def';

export default function ProfileScreen() {
  const { t } = useI18n();
  const { initialized, isAuthenticated, authorities } = useAuthenticated();
  const { create, creating, error: createError } = useCreateListing();
  const { create: createYacht, creating: creatingYacht, errors: yachtErrors } = useCreateYacht();
  const { data: settings, error, mutate } = useSWR<SettingsDef, Error>(isAuthenticated ? paths.settingsPersonal : null);
  const { photo } = useUserPhoto();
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
        <LegalLinks />
        <AppVersion />
      </ScrollView>
    );
  }

  const name = [settings?.firstName, settings?.lastName].filter(Boolean).join(' ');
  return (
    <ScrollView contentContainerStyle={styles.screen}>
      {settings && (
        <View style={[styles.account, styles.row]}>
          <Avatar name={name || settings.email} photo={photo} size={64} />
          <View style={styles.details}>
            {name !== '' && <Heading>{name}</Heading>}
            {settings.email && <Text style={styles.email}>{settings.email}</Text>}
          </View>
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
        {authorities.includes('BUSINESS_AUTHORITY') ? (
          <Button variant="outline" label={t('header.user.menu.dashboard')} onPress={() => router.push('/business')} />
        ) : (
          <>
            <Button variant="outline" label={t('header.become.skipper')} onPress={create} disabled={creating || creatingYacht} />
            <Alert tone="error" messages={createError ? [t(createError)] : []} />
            <Button variant="outline" label={t('header.list.yacht')} onPress={createYacht} disabled={creating || creatingYacht} />
            <Alert tone="error" messages={yachtErrors} />
          </>
        )}
        <Button variant="outline" label={t('settings.personal.security.title')} onPress={() => router.push('/settings/personal')} />
        <Button label={t('header.user.menu.logout')} onPress={onLogout} disabled={loggingOut} />
      </View>
      <LegalLinks />
      <AppVersion />
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { gap: space(6), padding: space(5) },
  account: { gap: space(1), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(4),
    borderWidth: 1,
    borderColor: colors.line,
    backgroundColor: colors.white,
  },
  details: { flex: 1, gap: space(1) },
  email: { fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  actions: { gap: space(3) },
});
