import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type { BookStatus, PaymentStatus } from '@/utils/shapes/booking-def';
import type * as Api from '@/utils/shapes/api-types';

type Tone = 'warning' | 'success' | 'error';

const tones: Record<BookStatus | PaymentStatus, Tone> = {
  APPROVAL_PENDING: 'warning',
  APPROVED: 'success',
  REJECTED: 'error',
  CANCELED: 'error',
  PAYMENT_PENDING: 'warning',
  PAYMENT_CONFIRMED: 'success',
  PAYMENT_FAILED: 'error',
};

const confirmationTones: Record<Api.BookingConfirmation, Tone> = {
  PENDING: 'warning',
  CONFIRMED: 'success',
  FAILED: 'error',
  CANCELED: 'error',
};

type Props = { bookStatus: BookStatus; paymentStatus: PaymentStatus; confirmation?: Api.BookingConfirmation };

const BookingBadges = ({ bookStatus, paymentStatus, confirmation }: Props) => {
  const { t } = useI18n();
  const waitsOnClosedBooking = confirmation === 'PENDING' && (bookStatus === 'CANCELED' || bookStatus === 'REJECTED');
  const badges = [
    { key: bookStatus, tone: tones[bookStatus] },
    { key: paymentStatus, tone: tones[paymentStatus] },
    ...(confirmation && !waitsOnClosedBooking
      ? [{ key: `BookingConfirmation.${confirmation}`, tone: confirmationTones[confirmation] }]
      : []),
  ];
  return (
    <View style={styles.badges}>
      {badges.map(badge => (
        <Text key={badge.key} style={[styles.badge, styles[badge.tone]]}>
          {t(badge.key)}
        </Text>
      ))}
    </View>
  );
};

export default BookingBadges;

const styles = StyleSheet.create({
  badges: { flexDirection: 'row', flexWrap: 'wrap', gap: space(1.5) },
  badge: {
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.control,
    fontFamily: fonts.sansBold,
    fontSize: 13,
  },
  warning: { backgroundColor: colors.warningTint, color: colors.warning },
  success: { backgroundColor: colors.successTint, color: colors.success },
  error: { backgroundColor: colors.dangerTint, color: colors.danger },
});
