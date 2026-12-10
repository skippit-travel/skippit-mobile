import { StyleSheet, View } from 'react-native';
import { Heading, Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

const PlaceholderScreen = ({ title }: { title: string }) => {
  const { t } = useI18n();
  return (
    <View style={styles.screen}>
      <Heading>{title}</Heading>
      <Paragraph>{t('app.placeholder.text')}</Paragraph>
    </View>
  );
};

export default PlaceholderScreen;

const styles = StyleSheet.create({
  screen: { flex: 1, gap: space(3), padding: space(5), backgroundColor: colors.white },
});
