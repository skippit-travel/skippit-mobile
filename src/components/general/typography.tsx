import { StyleSheet, Text, type TextProps } from 'react-native';
import { colors, fonts } from '@/styles/theme';

export const Heading = ({ style, ...props }: TextProps) => <Text accessibilityRole="header" {...props} style={[styles.heading, style]} />;

export const Paragraph = ({ style, ...props }: TextProps) => <Text {...props} style={[styles.paragraph, style]} />;

export const TextLink = ({ style, ...props }: TextProps) => <Text accessibilityRole="link" {...props} style={[styles.link, style]} />;

const styles = StyleSheet.create({
  heading: { fontFamily: fonts.display, fontSize: 30, lineHeight: 36, letterSpacing: -0.5, color: colors.ink },
  paragraph: { fontFamily: fonts.sans, fontSize: 16, lineHeight: 24, color: colors.muted },
  link: { fontFamily: fonts.sansSemiBold, fontSize: 16, lineHeight: 24, color: colors.primary },
});
