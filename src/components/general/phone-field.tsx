import { StyleSheet, View } from 'react-native';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import type PhoneDef from '@/utils/shapes/phone-def';

type Props = { label: string; value?: PhoneDef; error?: string; onChange: (phone: PhoneDef) => void };

const GREECE = '30';

const digits = (text: string) => text.replace(/\D/g, '');

const PhoneField = ({ label, value, error, onChange }: Props) => {
  const { t } = useI18n();
  const dialCode = digits(value?.dialCode ?? GREECE);
  const rawValue = value?.rawValue ?? '';
  const change = (code: string, number: string) => onChange({ dialCode: code, rawValue: number, value: number && code + number });
  return (
    <View style={styles.row}>
      <View style={styles.code}>
        <TextField
          label={t('app.phone.code')}
          value={`+${dialCode}`}
          onChangeText={text => change(digits(text), rawValue)}
          keyboardType="phone-pad"
          maxLength={5}
        />
      </View>
      <View style={styles.number}>
        <TextField
          label={label}
          value={rawValue}
          onChangeText={text => change(dialCode, digits(text))}
          error={error}
          keyboardType="phone-pad"
          autoComplete="tel-national"
        />
      </View>
    </View>
  );
};

export default PhoneField;

const styles = StyleSheet.create({
  row: { flexDirection: 'row', gap: space(3) },
  code: { width: 104 },
  number: { flex: 1 },
});
