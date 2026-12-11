import { useState } from 'react';
import { View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import SocialLogin from '@/components/auth/social-login';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import { TextLink } from '@/components/general/typography';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';
import { leaveAuth } from '@/utils/leave-auth';

type LoginValues = { username: string; password: string };

function validate(values: LoginValues) {
  const errors: FormErrors<LoginValues> = {};
  if (!values.username) errors.username = 'auth.login.email.null';
  if (!values.password) errors.password = 'auth.login.password.null';
  return errors;
}

export default function LoginScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<{ redirect?: string }>();
  const [error, setError] = useState<string>();
  const { values, errors, setValue, submit, submitting } = useForm({ username: '', password: '' }, validate);

  const onSubmit = () =>
    submit(async ({ username, password }) => {
      setError(undefined);
      try {
        await api.post(paths.authToken, { grant_type: 'password', scope: 'token idtoken', username, password });
        leaveAuth(params.redirect);
      } catch (err) {
        setError(err instanceof ApiError ? t(`auth.login.${err.status}`, { _: t('app.request.failed') }) : t('app.request.failed'));
      }
    });

  return (
    <AuthScreen
      title={t('auth.login.title')}
      subtitle={
        <>
          {t('auth.register.prompt')}{' '}
          <TextLink onPress={() => router.replace({ pathname: '/auth/register/user', params })}>{t('auth.register.link')}</TextLink>
        </>
      }
    >
      <View style={authStyles.form}>
        <TextField
          label={t('auth.login.email')}
          value={values.username}
          onChangeText={text => setValue('username')(text.trim())}
          error={errors.username}
          keyboardType="email-address"
          autoComplete="email"
          textContentType="username"
        />
        <TextField
          label={t('auth.login.password')}
          value={values.password}
          onChangeText={setValue('password')}
          error={errors.password}
          secureTextEntry
          autoComplete="current-password"
          textContentType="password"
        />
        <TextLink onPress={() => router.push('/auth/forgot')}>{t('auth.login.forgot')}</TextLink>
        <Alert tone="error" messages={error ? [error] : []} />
        <Button label={t('auth.login.login')} onPress={onSubmit} disabled={submitting} />
      </View>
      <SocialLogin roles={['role.user']} />
    </AuthScreen>
  );
}
