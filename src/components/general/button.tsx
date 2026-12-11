import { Pressable, StyleSheet, Text } from 'react-native';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = {
  label: string;
  accessibilityLabel?: string;
  onPress: () => void;
  disabled?: boolean;
  variant?: 'primary' | 'outline' | 'danger';
};

const Button = ({ label, accessibilityLabel = label, onPress, disabled, variant = 'primary' }: Props) => (
  <Pressable
    accessibilityRole="button"
    accessibilityLabel={accessibilityLabel}
    accessibilityState={{ disabled }}
    disabled={disabled}
    onPress={onPress}
    style={({ pressed }) => [styles.button, styles[variant], pressed && styles[`${variant}Pressed`], disabled && styles.disabled]}
  >
    <Text style={[styles.label, variant === 'outline' && styles.outlineLabel]}>{label}</Text>
  </Pressable>
);

export default Button;

const styles = StyleSheet.create({
  button: { height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: radius.control, paddingHorizontal: space(5) },
  primary: { backgroundColor: colors.primary },
  primaryPressed: { backgroundColor: colors.primaryHover },
  outline: { borderWidth: 1, borderColor: colors.line, backgroundColor: colors.white },
  outlinePressed: { backgroundColor: colors.tint },
  danger: { backgroundColor: colors.danger },
  dangerPressed: { backgroundColor: colors.dangerHover },
  disabled: { opacity: 0.6 },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.white },
  outlineLabel: { color: colors.ink },
});
