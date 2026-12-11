import { Pressable, StyleSheet, Text, View } from 'react-native';
import { ChevronRight } from 'lucide-react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props = { label: string; value?: string; onPress?: () => void };

const SettingsRow = ({ label, value, onPress }: Props) => (
  <Pressable
    accessibilityRole={onPress && 'button'}
    accessibilityLabel={label}
    accessibilityValue={{ text: value }}
    onPress={onPress}
    disabled={!onPress}
    style={({ pressed }) => [styles.row, pressed && styles.pressed]}
  >
    <View style={styles.texts}>
      <Text style={styles.label}>{label}</Text>
      {value !== undefined && <Text style={styles.value}>{value}</Text>}
    </View>
    {onPress && <ChevronRight size={20} color={colors.muted} />}
  </Pressable>
);

export default SettingsRow;

const styles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(4),
    paddingVertical: space(4),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  pressed: { backgroundColor: colors.tint },
  texts: { flex: 1, gap: space(0.5) },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
  value: { fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
});
