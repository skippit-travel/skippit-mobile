import { Pressable, StyleSheet, Text, type StyleProp, type ViewStyle } from 'react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props = { label: string; value?: string | null; placeholder: string; onPress: () => void; style?: StyleProp<ViewStyle> };

const FieldButton = ({ label, value, placeholder, onPress, style }: Props) => (
  <Pressable
    accessibilityRole="button"
    accessibilityLabel={label}
    onPress={onPress}
    style={({ pressed }) => [styles.field, pressed && styles.pressed, style]}
  >
    <Text style={styles.label}>{label}</Text>
    <Text numberOfLines={1} style={[styles.value, !value && styles.placeholder]}>
      {value || placeholder}
    </Text>
  </Pressable>
);

export default FieldButton;

const styles = StyleSheet.create({
  field: { flex: 1, gap: space(0.5), paddingHorizontal: space(4), paddingVertical: space(3) },
  pressed: { backgroundColor: colors.tint },
  label: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.ink },
  value: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  placeholder: { color: colors.muted },
});
