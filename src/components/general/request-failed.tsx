import { StyleSheet, View, type StyleProp, type ViewStyle } from 'react-native';
import { Paragraph, TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';

type Props = { onRetry: () => void; style?: StyleProp<ViewStyle> };

const RequestFailed = ({ onRetry, style }: Props) => {
  const { t } = useI18n();
  return (
    <View style={[styles.block, style]}>
      <Paragraph>{t('app.request.failed')}</Paragraph>
      <TextLink onPress={onRetry}>{t('app.retry')}</TextLink>
    </View>
  );
};

export default RequestFailed;

const styles = StyleSheet.create({
  block: { gap: space(2) },
});
