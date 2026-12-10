import { ActivityIndicator } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import useSWRImmutable from 'swr/immutable';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen from '@/components/auth/auth-screen';
import Button from '@/components/general/button';
import useI18n from '@/i18n/use-i18n';
import { colors } from '@/styles/theme';

const confirm = ([path, token]: [string, string]) => api.put(path, undefined, { token });

export default function VerifyEmailScreen() {
  const { t } = useI18n();
  const { token } = useLocalSearchParams<{ token: string }>();
  const { data, error } = useSWRImmutable([paths.authConfirm, token], confirm);

  if (error) return <AuthScreen title={t('auth.verify.failed.title')} subtitle={t('auth.verify.failed.text')} />;
  if (!data) {
    return (
      <AuthScreen title={t('auth.verify.pending')}>
        <ActivityIndicator color={colors.primary} />
      </AuthScreen>
    );
  }
  return (
    <AuthScreen title={t('auth.verify.done.title')} subtitle={t('auth.verify.done.text')}>
      <Button label={t('auth.verify.done.continue')} onPress={() => router.dismissAll()} />
    </AuthScreen>
  );
}
