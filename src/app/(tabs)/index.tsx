import { Image, StyleSheet, View } from 'react-native';
import { Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

export default function ExploreScreen() {
  const { t } = useI18n();
  return (
    <View style={styles.screen}>
      <Image source={require('@/assets/images/logo.png')} style={styles.logo} accessibilityLabel="Skippit" />
      <Paragraph>{t('app.placeholder.text')}</Paragraph>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, gap: space(4), padding: space(5), backgroundColor: colors.white },
  logo: { width: 160, height: 36, resizeMode: 'contain' },
});
