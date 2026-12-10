import type { ReactNode } from 'react';
import { KeyboardAvoidingView, ScrollView, StyleSheet, View } from 'react-native';
import { useHeaderHeight } from 'expo-router/react-navigation';
import { Heading, Paragraph } from '@/components/general/typography';
import { colors, space } from '@/styles/theme';

type Props = { title: string; subtitle?: ReactNode; children?: ReactNode };

const AuthScreen = ({ title, subtitle, children }: Props) => {
  const headerHeight = useHeaderHeight();
  return (
    <KeyboardAvoidingView style={styles.screen} behavior="padding" keyboardVerticalOffset={headerHeight}>
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <Heading>{title}</Heading>
        {subtitle !== undefined && <Paragraph style={styles.subtitle}>{subtitle}</Paragraph>}
        {children !== undefined && <View style={styles.body}>{children}</View>}
      </ScrollView>
    </KeyboardAvoidingView>
  );
};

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
