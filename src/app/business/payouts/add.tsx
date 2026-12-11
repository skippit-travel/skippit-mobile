import { View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import { isValidBIC, isValidIBAN } from 'ibantools';
import { mutate } from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import useForm, { type FormErrors } from '@/hooks/use-form';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';

type BankAccountValues = { holderName: string; bankName: string; iban: string; ibanConfirm: string; swift: string };

const message = (key: string) => `settings.payout.add.bank.account.${key}`;

const codeOf = (text: string) => text.replace(/\s/g, '').toUpperCase();

function validate({ holderName, bankName, iban, ibanConfirm, swift }: BankAccountValues) {
  const errors: FormErrors<BankAccountValues> = {};
  if (!holderName) errors.holderName = message('holderName.required');
  if (!bankName) errors.bankName = message('bankName.required');
  if (!iban) errors.iban = message('iban.required');
  else if (!isValidIBAN(iban)) errors.iban = message('iban.invalid');
  if (iban !== ibanConfirm) errors.ibanConfirm = message('ibanConfirm.match');
  if (!swift) errors.swift = message('swift.required');
  else if (!isValidBIC(swift)) errors.swift = message('swift.invalid');
  return errors;
}

export default function AddBankAccountScreen() {
  const { t } = useI18n();
  const navigation = useNavigation();
  const { error, save } = useSaving();
  const { values, errors, setValue, submit, submitting } = useForm(
    { holderName: '', bankName: '', iban: '', ibanConfirm: '', swift: '' },
    validate
  );

  const onSubmit = () =>
    submit(async account => {
      const saved = await save(async () => {
        await api.post(paths.settingsPayouts, { type: 'BANK_ACCOUNT', ...account });
        await mutate(paths.settingsPayouts);
      }, 'settings.personal.save.failed');
      if (saved && navigation.isFocused()) router.dismissTo('/business/payouts');
    });

  const codeField = (field: 'iban' | 'ibanConfirm' | 'swift') => (
    <TextField
      label={t(message(field))}
      value={values[field]}
      onChangeText={text => setValue(field)(codeOf(text))}
      error={errors[field]}
      autoCapitalize="characters"
      autoCorrect={false}
    />
  );

  return (
    <AuthScreen title={t(message('title'))}>
      <View style={authStyles.form}>
        <TextField
          label={t(message('holderName'))}
          value={values.holderName}
          onChangeText={setValue('holderName')}
          error={errors.holderName}
          autoCapitalize="words"
          autoComplete="name"
        />
        <TextField
          label={t(message('bankName'))}
          value={values.bankName}
          onChangeText={setValue('bankName')}
          error={errors.bankName}
          autoCapitalize="words"
        />
        {codeField('iban')}
        {codeField('ibanConfirm')}
        {codeField('swift')}
        <Alert tone="error" messages={error ? [t(error)] : []} />
        <Button label={t(message('submit'))} onPress={onSubmit} disabled={submitting} />
      </View>
    </AuthScreen>
  );
}
