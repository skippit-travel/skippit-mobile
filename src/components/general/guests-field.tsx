import { Pressable, StyleSheet, Text, View } from 'react-native';
import { Minus, Plus } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

type Props = { value: number; onChange: (value: number) => void };

const GuestsField = ({ value, onChange }: Props) => {
  const { t } = useI18n();
  const atMinimum = value <= 1;
  return (
    <View style={styles.field}>
      <Text style={styles.label}>{t('BusinessProfileCheckAvailability.guests')}</Text>
      <View style={styles.controls}>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('app.guests.fewer')}
          accessibilityState={{ disabled: atMinimum }}
          disabled={atMinimum}
          hitSlop={8}
          onPress={() => onChange(value - 1)}
          style={[styles.step, atMinimum && styles.disabled]}
        >
          <Minus size={18} color={colors.ink} />
        </Pressable>
        <Text accessibilityLabel={t('app.guests.count', { smart_count: value })} style={styles.value}>
          {value}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('app.guests.more')}
          hitSlop={8}
          onPress={() => onChange(value + 1)}
          style={styles.step}
        >
          <Plus size={18} color={colors.ink} />
        </Pressable>
      </View>
    </View>
  );
};

export default GuestsField;

const styles = StyleSheet.create({
  field: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: space(4),
    paddingVertical: space(3),
  },
  label: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.ink },
  controls: { flexDirection: 'row', alignItems: 'center', gap: space(4) },
  step: {
    width: 32,
    height: 32,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  disabled: { opacity: 0.4 },
  value: { minWidth: 20, textAlign: 'center', fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
});
