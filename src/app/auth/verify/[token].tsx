import { ActivityIndicator } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import useSWR from 'swr';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen from '@/components/auth/auth-screen';
import Button from '@/components/general/button';
import { TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors } from '@/styles/theme';

const confirm = ([path, token]: [string, string]) => api.put(path, undefined, { token });

export default function VerifyEmailScreen() {
  const { t } = useI18n();
  const { token } = useLocalSearchParams<{ token: string }>();
  const { data, error, mutate } = useSWR([paths.authConfirm, token], confirm, { revalidateIfStale: false });

  if (error instanceof ApiError && error.status < 500) {
    return <AuthScreen title={t('auth.verify.failed.title')} subtitle={t('auth.verify.failed.text')} />;
  }
  if (error) {
    return (
      <AuthScreen title={t('auth.verify.failed.title')} subtitle={t('app.request.failed')}>
        <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
      </AuthScreen>
    );
  }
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
