import type { ReactNode } from 'react';
import { KeyboardAvoidingView, Platform, ScrollView, StyleSheet, View } from 'react-native';
import { Heading, Paragraph } from '@/components/general/typography';
import { colors, space } from '@/styles/theme';

type Props = { title: string; subtitle?: ReactNode; children?: ReactNode };

const AuthScreen = ({ title, subtitle, children }: Props) => (
  <KeyboardAvoidingView style={styles.screen} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
    <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
      <Heading>{title}</Heading>
      {subtitle !== undefined && <Paragraph style={styles.subtitle}>{subtitle}</Paragraph>}
      {children !== undefined && <View style={styles.body}>{children}</View>}
    </ScrollView>
  </KeyboardAvoidingView>
);

export default AuthScreen;

export const authStyles = StyleSheet.create({
  form: { gap: space(5) },
  footer: { marginTop: space(6) },
});

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.white },
  content: { paddingHorizontal: space(5), paddingTop: space(4), paddingBottom: space(12) },
  subtitle: { marginTop: space(3) },
  body: { marginTop: space(8) },
});
