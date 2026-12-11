import type { ReactNode } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

type Props = { label: string; hint?: string; error?: string; children: ReactNode };

const FieldFrame = ({ label, hint, error, children }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.field}>
      <Text style={styles.label}>{label}</Text>
      {hint && <Text style={styles.hint}>{hint}</Text>}
      {children}
      {error !== undefined && <Text style={styles.error}>{t(error)}</Text>}
    </View>
  );
};

export default FieldFrame;

const styles = StyleSheet.create({
  field: { gap: space(1.5) },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 14, color: colors.ink },
  hint: { fontFamily: fonts.sans, fontSize: 14, lineHeight: 20, color: colors.muted },
  error: { fontFamily: fonts.sans, fontSize: 14, color: colors.danger },
});
