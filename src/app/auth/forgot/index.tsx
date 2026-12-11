import { useState } from 'react';
import { View } from 'react-native';
import { router } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import { TextLink } from '@/components/general/typography';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';

type ForgotValues = { username: string };

function validate(values: ForgotValues) {
  const errors: FormErrors<ForgotValues> = {};
  if (!values.username) errors.username = 'auth.login.email.null';
  return errors;
}

export default function ForgotPasswordScreen() {
  const { t } = useI18n();
  const [sent, setSent] = useState(false);
  const [error, setError] = useState<string>();
  const { values, errors, setValue, submit, submitting } = useForm({ username: '' }, validate);

  const onSubmit = () =>
    submit(async ({ username }) => {
      setError(undefined);
      try {
        await api.post(paths.authForgot, username);
        setSent(true);
      } catch (err) {
        setError(err instanceof ApiError && err.status === 429 ? 'auth.forgot.429' : 'auth.forgot.failed');
      }
    });

  return (
    <AuthScreen title={t('auth.forgot.title')} subtitle={sent ? undefined : t('auth.forgot.subtitle')}>
      {sent ? (
        <Alert tone="success" messages={[t('auth.forgot.success')]} />
      ) : (
        <View style={authStyles.form}>
          <TextField
            label={t('auth.forgot.email')}
            value={values.username}
            onChangeText={text => setValue('username')(text.trim())}
            error={errors.username}
            keyboardType="email-address"
            autoComplete="email"
          />
          <Alert tone="error" messages={error ? [t(error)] : []} />
          <Button label={t('auth.forgot.submit')} onPress={onSubmit} disabled={submitting} />
        </View>
      )}
      <View style={authStyles.footer}>
        <TextLink onPress={() => router.back()}>{t('auth.forgot.back')}</TextLink>
      </View>
    </AuthScreen>
  );
}
