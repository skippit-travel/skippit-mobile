import { useState } from 'react';
import { View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import { TextLink } from '@/components/general/typography';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';

type ChangeValues = { passwordNew: string; passwordRepeat: string };

function validate(values: ChangeValues) {
  const errors: FormErrors<ChangeValues> = {};
  if (!values.passwordNew) errors.passwordNew = 'RegisterForm.password.required';
  else if (values.passwordNew.length < 8) errors.passwordNew = 'RegisterForm.password.length';
  if (!values.passwordRepeat) errors.passwordRepeat = 'RegisterForm.passwordRepeat.required';
  if (values.passwordNew && values.passwordRepeat && values.passwordNew !== values.passwordRepeat) {
    errors.passwordRepeat = 'RegisterForm.passwordRepeat.no.match';
  }
  return errors;
}

export default function ForgotPasswordChangeScreen() {
  const { t } = useI18n();
  const { token } = useLocalSearchParams<{ token?: string }>();
  const [changed, setChanged] = useState(false);
  const [error, setError] = useState<string>();
  const { values, errors, setValue, submit, submitting } = useForm({ passwordNew: '', passwordRepeat: '' }, validate);

  const onSubmit = () =>
    submit(async passwords => {
      setError(undefined);
      try {
        await api.put(paths.authForgot, { token, ...passwords });
        setChanged(true);
      } catch (err) {
        setError(err instanceof ApiError && err.status === 404 ? 'auth.forgot.change.expired' : 'auth.forgot.change.failed');
      }
    });

  return (
    <AuthScreen title={t('auth.forgot.change.title')}>
      {changed ? (
        <>
          <Alert tone="success" messages={[t('auth.forgot.change.success')]} />
          <View style={authStyles.footer}>
            <TextLink onPress={() => router.replace('/auth/login')}>{t('auth.login.login')}</TextLink>
          </View>
        </>
      ) : (
        <View style={authStyles.form}>
          <TextField
            label={t('auth.forgot.change.password.new')}
            value={values.passwordNew}
            onChangeText={setValue('passwordNew')}
            error={errors.passwordNew}
            secureTextEntry
            autoComplete="new-password"
          />
          <TextField
            label={t('auth.forgot.change.password.repeat')}
            value={values.passwordRepeat}
            onChangeText={setValue('passwordRepeat')}
            error={errors.passwordRepeat}
            secureTextEntry
            autoComplete="new-password"
          />
          <Alert tone="error" messages={error ? [t(error)] : []} />
          <Button label={t('auth.forgot.change.submit')} onPress={onSubmit} disabled={submitting} />
        </View>
      )}
    </AuthScreen>
  );
}
