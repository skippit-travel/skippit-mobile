import { useState } from 'react';
import { StyleSheet, TextInput, type TextInputProps } from 'react-native';
import FieldFrame from '@/components/general/field-frame';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = Omit<TextInputProps, 'style'> & { label: string; hint?: string; error?: string };

const TextField = ({ label, hint, error, ...props }: Props) => {
  const [focused, setFocused] = useState(false);
  return (
    <FieldFrame label={label} hint={hint} error={error}>
      <TextInput
        accessibilityLabel={label}
        autoCapitalize="none"
        placeholderTextColor={colors.muted}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        {...props}
        style={[styles.input, props.multiline && styles.multiline, focused && styles.focused, error !== undefined && styles.invalid]}
      />
    </FieldFrame>
  );
};

export default TextField;

const styles = StyleSheet.create({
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
  multiline: { height: 140, paddingTop: space(3), textAlignVertical: 'top' },
  focused: { borderColor: colors.focus },
  invalid: { borderColor: colors.danger },
});
