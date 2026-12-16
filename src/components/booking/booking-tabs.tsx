import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props<T extends string> = {
  tabs: { value: T; label: string; accessibilityLabel?: string }[];
  selected: T;
  onSelect: (value: T) => void;
};

const BookingTabs = <T extends string>({ tabs, selected, onSelect }: Props<T>) => (
  <View>
    <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.tabs}>
      {tabs.map(({ value, label, accessibilityLabel }) => (
        <Pressable
          key={value}
          accessibilityRole="tab"
          accessibilityLabel={accessibilityLabel ?? label}
          accessibilityState={{ selected: value === selected }}
          hitSlop={space(2)}
          onPress={() => onSelect(value)}
          style={[styles.tab, value === selected && styles.active]}
        >
          <Text style={[styles.label, value === selected && styles.selected]}>{label}</Text>
        </Pressable>
      ))}
    </ScrollView>
  </View>
);

export default BookingTabs;

const styles = StyleSheet.create({
  tabs: { gap: space(5), paddingHorizontal: space(5) },
  tab: { minHeight: 44, justifyContent: 'center', borderBottomWidth: 2, borderBottomColor: colors.white },
  active: { borderBottomColor: colors.primary },
  label: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.muted },
  selected: { color: colors.ink },
});
