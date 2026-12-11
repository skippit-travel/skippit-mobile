import { useState } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { toRealDate } from '@/utils/date';

type Props = { value?: string; error?: string; onChange: (value: string | undefined) => void };

const fields = [
  { part: 'day', length: 2 },
  { part: 'month', length: 2 },
  { part: 'year', length: 4 },
] as const;

const BirthdayField = ({ value = '', error, onChange }: Props) => {
  const { t } = useI18n();
  const [parts, setParts] = useState(() => {
    const [year = '', month = '', day = ''] = value.split('-');
    return { day, month, year };
  });
  const complete = parts.day !== '' && parts.month !== '' && parts.year.length === 4;
  const message = complete && !toRealDate(parts) ? 'app.birthday.invalid' : error;

  function onChangePart(part: keyof typeof parts, text: string) {
    const next = { ...parts, [part]: text.replace(/\D/g, '') };
    setParts(next);
    onChange(toRealDate(next));
  }

  return (
    <View style={styles.field}>
      <View style={styles.parts}>
        {fields.map(({ part, length }) => (
          <View key={part} style={styles.part}>
            <TextField
              label={t(`app.birthday.${part}`)}
              value={parts[part]}
              onChangeText={text => onChangePart(part, text)}
              keyboardType="number-pad"
              maxLength={length}
            />
          </View>
        ))}
      </View>
      {message !== undefined && <Text style={styles.error}>{t(message)}</Text>}
    </View>
  );
};

export default BirthdayField;

const styles = StyleSheet.create({
  field: { gap: space(1.5) },
  parts: { flexDirection: 'row', gap: space(3) },
  part: { flex: 1 },
  error: { fontFamily: fonts.sans, fontSize: 14, color: colors.danger },
});
