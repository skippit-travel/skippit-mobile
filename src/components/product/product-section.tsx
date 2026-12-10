import type { ReactNode } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props = { title?: string; children: ReactNode };

const ProductSection = ({ title, children }: Props) => (
  <View style={styles.section}>
    {title && (
      <Text accessibilityRole="header" style={styles.title}>
        {title}
      </Text>
    )}
    {children}
  </View>
);

export default ProductSection;

const styles = StyleSheet.create({
  section: { gap: space(4), paddingVertical: space(6), borderTopWidth: 1, borderTopColor: colors.line },
  title: { fontFamily: fonts.display, fontSize: 21, letterSpacing: -0.3, color: colors.ink },
});
