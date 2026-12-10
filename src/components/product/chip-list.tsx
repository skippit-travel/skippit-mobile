import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = { title: string; items: { key: string | number; label?: string }[] };

const ChipList = ({ title, items }: Props) => {
  if (!items.length) return null;
  return (
    <View style={styles.group}>
      <Text accessibilityRole="header" style={styles.title}>
        {title}
      </Text>
      <View style={styles.chips}>
        {items.map(item => (
          <Text key={item.key} style={styles.chip}>
            {item.label}
          </Text>
        ))}
      </View>
    </View>
  );
};

export default ChipList;

const styles = StyleSheet.create({
  group: { gap: space(3) },
  title: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  chips: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  chip: {
    overflow: 'hidden',
    paddingHorizontal: space(3),
    paddingVertical: space(1.5),
    borderRadius: radius.control,
    backgroundColor: colors.tint,
    fontFamily: fonts.sans,
    fontSize: 14,
    color: colors.ink,
  },
});
