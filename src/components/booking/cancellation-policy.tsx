import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatDayMonth } from '@/utils/date';
import type { CancellationDef } from '@/utils/shapes/booking-def';

const CancellationPolicy = ({ cancellation }: { cancellation: CancellationDef }) => {
  const { t } = useI18n();
  const full = formatDayMonth(cancellation.fullRefundDate);
  const partial = formatDayMonth(cancellation.partialRefundDate);
  return (
    <View style={styles.policy}>
      <Text style={styles.line}>{t('BookingDetailsContent.refund.full', { date: full })}</Text>
      <Text style={styles.line}>
        {t('BookingDetailsContent.refund.partial', { percent: cancellation.partialRefundPercent, date: partial })}
      </Text>
      <Text style={styles.line}>{t('BookingDetailsContent.refund.no', { date: partial })}</Text>
    </View>
  );
};

export default CancellationPolicy;

const styles = StyleSheet.create({
  policy: { gap: space(1.5) },
  line: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.body },
});
