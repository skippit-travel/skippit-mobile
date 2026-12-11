import { useState } from 'react';
import { View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import SettingsScreen from '@/components/settings/settings-screen';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';
import type SettingsDef from '@/utils/shapes/settings-def';
import { isEmail } from '@/utils/validation';

type EmailValues = { email: string };

function validate({ email }: EmailValues) {
  const errors: FormErrors<EmailValues> = {};
  if (!email) errors.email = 'RegisterForm.email.required';
  else if (!isEmail(email)) errors.email = 'RegisterForm.email.invalid';
  return errors;
}

const EmailForm = ({ email }: SettingsDef) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const [error, setError] = useState<string>();
  const { values, errors, setValue, submit, submitting } = useForm({ email: email ?? '' }, validate);

  const onSubmit = () =>
    submit(async change => {
      setError(undefined);
      try {
        await api.put(paths.settingsPersonalEmail, change);
        if (navigation.isFocused()) router.back();
      } catch (err) {
        setError(err instanceof ApiError && err.status === 409 ? 'settings.personal.email.409' : 'settings.personal.save.failed');
      }
    });

  return (
    <View style={authStyles.form}>
      <TextField
        label={t('user.email')}
        value={values.email}
        onChangeText={text => setValue('email')(text.trim())}
        error={errors.email}
        keyboardType="email-address"
        autoComplete="email"
      />
      <Alert tone="error" messages={error ? [t(error)] : []} />
      <Button label={t('settings.save')} onPress={onSubmit} disabled={submitting} />
    </View>
  );
};

export default function EmailScreen() {
  const { t } = useI18n();
  return <SettingsScreen title={t('app.email.title')}>{settings => <EmailForm {...settings} />}</SettingsScreen>;
}
