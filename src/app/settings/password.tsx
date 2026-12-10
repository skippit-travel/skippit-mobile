import { useState } from 'react';
import { View } from 'react-native';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useI18n from '@/i18n/use-i18n';

type PasswordValues = { passwordOld: string; passwordNew: string; passwordRepeat: string };

function validate(values: PasswordValues) {
  const errors: FormErrors<PasswordValues> = {};
  if (!values.passwordOld) errors.passwordOld = 'settings.change.password.old.required';
  if (!values.passwordNew) errors.passwordNew = 'settings.change.password.new.required';
  else if (values.passwordNew.length < 8) errors.passwordNew = 'settings.change.password.new.length';
  if (!values.passwordRepeat) errors.passwordRepeat = 'settings.change.password.repeat.required';
  else if (values.passwordNew !== values.passwordRepeat) errors.passwordRepeat = 'settings.change.password.repeat.match';
  return errors;
}

export default function ChangePasswordScreen() {
  const { t } = useI18n();
  const [changed, setChanged] = useState(false);
  const [error, setError] = useState<string>();
  const { values, errors, setValue, submit, submitting, reset } = useForm(
    { passwordOld: '', passwordNew: '', passwordRepeat: '' },
    validate
  );

  const onSubmit = () =>
    submit(async passwords => {
      setError(undefined);
      setChanged(false);
      try {
        await api.put(paths.settingsPersonalPassword, passwords);
        reset();
        setChanged(true);
      } catch (err) {
        setError(err instanceof ApiError && err.status === 400 ? 'settings.change.password.old.wrong' : 'settings.personal.save.failed');
      }
    });

  return (
    <AuthScreen title={t('settings.change.password')}>
      <View style={authStyles.form}>
        <TextField
          label={t('settings.change.password.old')}
          value={values.passwordOld}
          onChangeText={setValue('passwordOld')}
          error={errors.passwordOld}
          secureTextEntry
          autoComplete="current-password"
        />
        <TextField
          label={t('settings.change.password.new')}
          value={values.passwordNew}
          onChangeText={setValue('passwordNew')}
          error={errors.passwordNew}
          secureTextEntry
          autoComplete="new-password"
        />
        <TextField
          label={t('settings.change.password.repeat')}
          value={values.passwordRepeat}
          onChangeText={setValue('passwordRepeat')}
          error={errors.passwordRepeat}
          secureTextEntry
          autoComplete="new-password"
        />
        <Alert tone="error" messages={error ? [t(error)] : []} />
        <Alert tone="success" messages={changed ? [t('app.password.changed')] : []} />
        <Button label={t('settings.save')} onPress={onSubmit} disabled={submitting} />
      </View>
    </AuthScreen>
  );
}
