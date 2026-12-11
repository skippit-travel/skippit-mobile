import { StyleSheet, Text, View } from 'react-native';
import BookingBadges from '@/components/booking/booking-badges';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatTripDates } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

const BusinessBookingCard = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  return (
    <View style={styles.card}>
      <View style={styles.main}>
        <Text numberOfLines={1} style={styles.name}>
          {booking.user?.name}
        </Text>
        <Text style={styles.details}>
          {`${formatTripDates(booking.from, booking.to)} · ${t('BusinessBookingTeaser.guests', { smart_count: booking.guests })}`}
        </Text>
        <Text numberOfLines={1} style={styles.details}>
          {booking.product.name}
        </Text>
        <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} />
      </View>
      <View style={styles.side}>
        <Text style={styles.total}>{formatCurrency(booking.offer.total / 100)}</Text>
        <Text style={styles.details}>{`#${booking.id}`}</Text>
      </View>
    </View>
  );
};

export default BusinessBookingCard;

const styles = StyleSheet.create({
  card: { flexDirection: 'row', gap: space(3), paddingVertical: space(4), borderBottomWidth: 1, borderBottomColor: colors.line },
  main: { flex: 1, gap: space(1.5) },
  name: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  side: { alignItems: 'flex-end', gap: space(1) },
  total: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
});
