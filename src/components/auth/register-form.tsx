import { useState } from 'react';
import { Linking, View } from 'react-native';
import { router } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import CheckboxField from '@/components/general/checkbox-field';
import TextField from '@/components/general/text-field';
import { TextLink } from '@/components/general/typography';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';
import { config } from '@/utils/config';
import { isEmail } from '@/utils/validation';

const initialValues = { email: '', firstName: '', lastName: '', password: '', passwordRepeat: '', acceptTerms: false };

type RegisterValues = typeof initialValues;
type ValidationErrors = { errors?: { code: string }[] };

function validate(values: RegisterValues) {
  const errors: FormErrors<RegisterValues> = {};
  if (!values.email) errors.email = 'RegisterForm.email.required';
  else if (!isEmail(values.email)) errors.email = 'RegisterForm.email.invalid';
  if (!values.firstName) errors.firstName = 'RegisterForm.firstName.required';
  if (!values.lastName) errors.lastName = 'RegisterForm.lastName.required';
  if (!values.password) errors.password = 'RegisterForm.password.required';
  else if (values.password.length < 8) errors.password = 'RegisterForm.password.length';
  if (!values.passwordRepeat) errors.passwordRepeat = 'RegisterForm.passwordRepeat.required';
  if (values.password && values.passwordRepeat && values.password !== values.passwordRepeat) {
    errors.passwordRepeat = 'RegisterForm.passwordRepeat.no.match';
  }
  if (!values.acceptTerms) errors.acceptTerms = 'RegisterForm.terms.required';
  return errors;
}

function errorsOf(err: unknown, t: (key: string) => string) {
  if (!(err instanceof ApiError)) return [t('app.request.failed')];
  const validationErrors = (err.data as ValidationErrors | null)?.errors;
  if (err.status === 400 && validationErrors?.length) return validationErrors.map(error => t(error.code));
  if (err.status === 409) return [t('RegisterForm.409')];
  if (err.status === 429) return [t('auth.register.429')];
  return [t('app.request.failed')];
}

const RegisterForm = ({ roles }: { roles: string[] }) => {
  const { t } = useI18n();
  const [serverErrors, setServerErrors] = useState<string[]>([]);
  const { values, errors, setValue, submit, submitting } = useForm(initialValues, validate);

  const onSubmit = () =>
    submit(async registration => {
      setServerErrors([]);
      try {
        await api.post(paths.authRegister, { roles, ...registration });
        router.replace({ pathname: '/auth/registered', params: { email: registration.email } });
      } catch (err) {
        setServerErrors(errorsOf(err, t));
      }
    });

  return (
    <View style={authStyles.form}>
      <TextField
        label={t('RegisterForm.email')}
        value={values.email}
        onChangeText={text => setValue('email')(text.trim())}
        error={errors.email}
        keyboardType="email-address"
        autoComplete="email"
      />
      <TextField
        label={t('RegisterForm.firstName')}
        value={values.firstName}
        onChangeText={setValue('firstName')}
        error={errors.firstName}
        autoCapitalize="words"
        autoComplete="given-name"
      />
      <TextField
        label={t('RegisterForm.lastName')}
        value={values.lastName}
        onChangeText={setValue('lastName')}
        error={errors.lastName}
        autoCapitalize="words"
        autoComplete="family-name"
      />
      <TextField
        label={t('RegisterForm.password')}
        value={values.password}
        onChangeText={setValue('password')}
        error={errors.password}
        secureTextEntry
        autoComplete="new-password"
      />
      <TextField
        label={t('RegisterForm.passwordRepeat')}
        value={values.passwordRepeat}
        onChangeText={setValue('passwordRepeat')}
        error={errors.passwordRepeat}
        secureTextEntry
        autoComplete="new-password"
      />
      <CheckboxField
        label={`${t('RegisterForm.accept')} ${t('RegisterForm.terms')}`}
        checked={values.acceptTerms}
        onChange={setValue('acceptTerms')}
        error={errors.acceptTerms}
      >
        {t('RegisterForm.accept')}{' '}
        <TextLink onPress={() => Linking.openURL(`${config.webUrl}/legal/terms`)}>{t('RegisterForm.terms')}</TextLink>
      </CheckboxField>
      <Alert tone="error" messages={serverErrors} />
      <Button label={t('RegisterForm.register')} onPress={onSubmit} disabled={submitting} />
    </View>
  );
};

export default RegisterForm;
