import { useState } from 'react';
import { View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import SettingsScreen from '@/components/settings/settings-screen';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';
import type SettingsDef from '@/utils/shapes/settings-def';

type NameValues = { firstName: string; lastName: string };

function validate({ firstName, lastName }: NameValues) {
  const errors: FormErrors<NameValues> = {};
  if (!firstName.trim()) errors.firstName = 'RegisterForm.firstName.required';
  else if (firstName.trim().length < 2) errors.firstName = 'app.name.length';
  if (!lastName.trim()) errors.lastName = 'RegisterForm.lastName.required';
  else if (lastName.trim().length < 2) errors.lastName = 'app.name.length';
  return errors;
}

const NameForm = ({ firstName, lastName }: SettingsDef) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const [failed, setFailed] = useState(false);
  const { values, errors, setValue, submit, submitting } = useForm({ firstName: firstName ?? '', lastName: lastName ?? '' }, validate);

  const onSubmit = () =>
    submit(async name => {
      setFailed(false);
      try {
        await api.put(paths.settingsPersonalName, { firstName: name.firstName.trim(), lastName: name.lastName.trim() });
        if (navigation.isFocused()) router.back();
      } catch {
        setFailed(true);
      }
    });

  return (
    <View style={authStyles.form}>
      <TextField
        label={t('user.firstName')}
        value={values.firstName}
        onChangeText={setValue('firstName')}
        error={errors.firstName}
        autoCapitalize="words"
        autoComplete="given-name"
      />
      <TextField
        label={t('user.lastName')}
        value={values.lastName}
        onChangeText={setValue('lastName')}
        error={errors.lastName}
        autoCapitalize="words"
        autoComplete="family-name"
      />
      <Alert tone="error" messages={failed ? [t('settings.personal.save.failed')] : []} />
      <Button label={t('settings.save')} onPress={onSubmit} disabled={submitting} />
    </View>
  );
};

export default function NameScreen() {
  const { t } = useI18n();
  return (
    <SettingsScreen title={t('app.name.title')} subtitle={t('app.name.text')}>
      {settings => <NameForm {...settings} />}
    </SettingsScreen>
  );
}
