import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type { BookStatus, PaymentStatus } from '@/utils/shapes/booking-def';

type Tone = 'warning' | 'success' | 'error';

const tones: Record<BookStatus | PaymentStatus, Tone> = {
  APPROVAL_PENDING: 'warning',
  APPROVED: 'success',
  REJECTED: 'error',
  CANCELED: 'error',
  PAYMENT_PENDING: 'warning',
  PAYMENT_CONFIRMED: 'success',
};

type Props = { bookStatus: BookStatus; paymentStatus: PaymentStatus };

const BookingBadges = ({ bookStatus, paymentStatus }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.badges}>
      {[bookStatus, paymentStatus].map(status => (
        <Text key={status} style={[styles.badge, styles[tones[status]]]}>
          {t(status)}
        </Text>
      ))}
    </View>
  );
};

export default BookingBadges;

const styles = StyleSheet.create({
  badges: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  badge: {
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.control,
    fontFamily: fonts.sansSemiBold,
    fontSize: 13,
  },
  warning: { backgroundColor: colors.tintStrong, color: colors.ink },
  success: { backgroundColor: colors.ink, color: colors.white },
  error: { backgroundColor: colors.dangerTint, color: colors.danger },
});
