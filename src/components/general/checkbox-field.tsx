import type { ReactNode } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { Check } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = { label: string; children?: ReactNode; checked: boolean; onChange: (checked: boolean) => void; error?: string };

const CheckboxField = ({ label, children, checked, onChange, error }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.field}>
      <View style={styles.row}>
        <Pressable
          accessibilityRole="checkbox"
          accessibilityLabel={label}
          accessibilityState={{ checked }}
          onPress={() => onChange(!checked)}
          hitSlop={8}
          style={[styles.box, checked && styles.checked, error !== undefined && styles.invalid]}
        >
          {checked && <Check size={16} color={colors.white} strokeWidth={3} />}
        </Pressable>
        <Text style={styles.label}>{children ?? label}</Text>
      </View>
      {error !== undefined && <Text style={styles.error}>{t(error)}</Text>}
    </View>
  );
};

export default CheckboxField;

const styles = StyleSheet.create({
  field: { gap: space(1.5) },
  row: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  box: {
    width: 22,
    height: 22,
    borderWidth: 1.5,
    borderColor: colors.line,
    borderRadius: radius.control / 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  checked: { backgroundColor: colors.primary, borderColor: colors.primary },
  invalid: { borderColor: colors.danger },
  label: { flex: 1, fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.body },
  error: { fontFamily: fonts.sans, fontSize: 14, color: colors.danger },
});
