import { router, useLocalSearchParams } from 'expo-router';
import AuthScreen from '@/components/auth/auth-screen';
import Button from '@/components/general/button';
import useI18n from '@/i18n/use-i18n';

export default function RegisteredScreen() {
  const { t } = useI18n();
  const { email } = useLocalSearchParams<{ email: string }>();
  return (
    <AuthScreen title={t('app.registered.title')} subtitle={t('app.registered.text', { email })}>
      <Button label={t('app.registered.continue')} onPress={() => router.dismissAll()} />
    </AuthScreen>
  );
}
