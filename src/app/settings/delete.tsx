import { useState } from 'react';
import { Alert as NativeAlert, View } from 'react-native';
import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { logout } from '@/auth/auth-store';
import { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import { Paragraph } from '@/components/general/typography';
import SettingsScreen from '@/components/settings/settings-screen';
import useI18n from '@/i18n/use-i18n';

const DeleteAccount = () => {
  const { t } = useI18n();
  const [deleting, setDeleting] = useState(false);
  const [failed, setFailed] = useState(false);

  async function onConfirm() {
    setFailed(false);
    setDeleting(true);
    try {
      await api.del(paths.users);
    } catch {
      setFailed(true);
      setDeleting(false);
      return;
    }
    // the backend ended every session with the account, so a failed revoke changes nothing
    logout().catch(() => {});
    router.dismissAll();
    NativeAlert.alert(t('app.account.deleted'));
  }

  const onPress = () =>
    NativeAlert.alert(t('app.account.delete.confirm'), t('app.account.delete.final'), [
      { text: t('settings.cancel'), style: 'cancel' },
      { text: t('app.account.delete'), style: 'destructive', onPress: onConfirm },
    ]);

  return (
    <View style={authStyles.form}>
      <Paragraph>{t('app.account.delete.login')}</Paragraph>
      <Paragraph>{t('app.account.delete.listings')}</Paragraph>
      <Paragraph>{t('app.account.delete.bookings')}</Paragraph>
      <Alert tone="error" messages={failed ? [t('app.account.delete.failed')] : []} />
      <Button variant="danger" label={t('app.account.delete')} onPress={onPress} disabled={deleting} />
    </View>
  );
};

export default function DeleteAccountScreen() {
  const { t } = useI18n();
  return <SettingsScreen title={t('app.account.delete')}>{() => <DeleteAccount />}</SettingsScreen>;
}
