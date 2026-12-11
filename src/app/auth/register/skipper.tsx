import { router } from 'expo-router';
import AuthScreen from '@/components/auth/auth-screen';
import RegisterForm from '@/components/auth/register-form';
import SocialLogin from '@/components/auth/social-login';
import { TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';

const roles = ['role.user', 'role.business'];

export default function SkipperRegisterScreen() {
  const { t } = useI18n();
  return (
    <AuthScreen
      title={t('BusinessRegisterPage.title')}
      subtitle={
        <>
          {t('auth.login.prompt')} <TextLink onPress={() => router.replace('/auth/login')}>{t('auth.login.login')}</TextLink>
        </>
      }
    >
      <RegisterForm roles={roles} />
      <SocialLogin roles={roles} />
    </AuthScreen>
  );
}
