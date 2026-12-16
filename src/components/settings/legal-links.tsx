import { Linking, StyleSheet, View } from 'react-native';
import { TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { config } from '@/utils/config';

const LegalLinks = () => {
  const { t } = useI18n();
  return (
    <View style={styles.links}>
      <TextLink onPress={() => Linking.openURL(`${config.webUrl}/legal/privacy`)}>{t('footer.privacy')}</TextLink>
      <TextLink onPress={() => Linking.openURL(`${config.webUrl}/legal/terms`)}>{t('footer.terms')}</TextLink>
    </View>
  );
};

export default LegalLinks;

const styles = StyleSheet.create({
  links: { flexDirection: 'row', flexWrap: 'wrap', justifyContent: 'center', gap: space(5) },
});
