import { Pressable, StyleSheet, Text, View } from 'react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props = { label: string; checked: boolean; onPress: () => void };

const RadioField = ({ label, checked, onPress }: Props) => (
  <Pressable accessibilityRole="radio" accessibilityLabel={label} accessibilityState={{ checked }} onPress={onPress} style={styles.row}>
    <View style={[styles.radio, checked && styles.checked]}>{checked && <View style={styles.dot} />}</View>
    <Text style={styles.label}>{label}</Text>
  </Pressable>
);

export default RadioField;

const styles = StyleSheet.create({
  row: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  radio: {
    width: 22,
    height: 22,
    borderRadius: 11,
    borderWidth: 1.5,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  checked: { borderColor: colors.primary },
  dot: { width: 12, height: 12, borderRadius: 6, backgroundColor: colors.primary },
  label: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.body },
});
