import { useState } from 'react';
import { StyleSheet, Text, TextInput, View, type TextInputProps } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = Omit<TextInputProps, 'style'> & { label: string; error?: string };

const TextField = ({ label, error, ...props }: Props) => {
  const { t } = useI18n();
  const [focused, setFocused] = useState(false);
  return (
    <View style={styles.field}>
      <Text style={styles.label}>{label}</Text>
      <TextInput
        accessibilityLabel={label}
        autoCapitalize="none"
        placeholderTextColor={colors.muted}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        {...props}
        style={[styles.input, focused && styles.focused, error !== undefined && styles.invalid]}
      />
      {error !== undefined && <Text style={styles.error}>{t(error)}</Text>}
    </View>
  );
};

export default TextField;

const styles = StyleSheet.create({
  field: { gap: space(1.5) },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 14, color: colors.ink },
  input: {
    height: 48,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
    paddingHorizontal: space(3.5),
    fontFamily: fonts.sans,
    fontSize: 16,
    color: colors.body,
    backgroundColor: colors.white,
  },
  focused: { borderColor: colors.focus },
  invalid: { borderColor: colors.danger },
  error: { fontFamily: fonts.sans, fontSize: 14, color: colors.danger },
});
