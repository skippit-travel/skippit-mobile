import { router, useLocalSearchParams } from 'expo-router';
import AuthScreen from '@/components/auth/auth-screen';
import RegisterForm from '@/components/auth/register-form';
import SocialLogin from '@/components/auth/social-login';
import { TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';

const roles = ['role.user'];

export default function UserRegisterScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<{ redirect?: string }>();
  return (
    <AuthScreen
      title={t('UserRegisterPage.title')}
      subtitle={
        <>
          {t('auth.login.prompt')}{' '}
          <TextLink onPress={() => router.replace({ pathname: '/auth/login', params })}>{t('auth.login.login')}</TextLink>
        </>
      }
    >
      <RegisterForm roles={roles} />
      <SocialLogin roles={roles} />
    </AuthScreen>
  );
}
