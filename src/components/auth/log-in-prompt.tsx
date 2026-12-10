import { StyleSheet, View } from 'react-native';
import { router } from 'expo-router';
import Button from '@/components/general/button';
import { Heading, Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

type Props = { text: string; title?: string; redirect?: string };

const LogInPrompt = ({ text, title, redirect }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.prompt}>
      {title && <Heading>{title}</Heading>}
      <Paragraph>{text}</Paragraph>
      <Button label={t('header.login')} onPress={() => router.push({ pathname: '/auth/login', params: redirect ? { redirect } : {} })} />
    </View>
  );
};

export default LogInPrompt;

const styles = StyleSheet.create({
  prompt: { flex: 1, gap: space(4), padding: space(5), backgroundColor: colors.white },
});
