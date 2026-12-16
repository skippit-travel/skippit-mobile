import { Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import BookingBadges from '@/components/booking/booking-badges';
import DepartureDate from '@/components/booking/departure-date';
import BookingActions from '@/components/business/booking-actions';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatTripDates } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

const BusinessBookingCard = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  return (
    <View style={styles.card}>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={`${booking.user?.name} #${booking.id}`}
        onPress={() => router.push({ pathname: '/business/bookings/[id]', params: { id: String(booking.id) } })}
        style={({ pressed }) => [styles.booking, pressed && styles.pressed]}
      >
        <DepartureDate date={booking.from} />
        <View style={styles.main}>
          <Text numberOfLines={1} style={styles.name}>
            {booking.user?.name}
          </Text>
          <Text style={styles.details}>
            {[
              formatTripDates(booking.from, booking.to),
              t('BusinessBookingTeaser.guests', { smart_count: booking.guests }),
              booking.departure?.name,
            ]
              .filter(Boolean)
              .join(' · ')}
          </Text>
          <Text numberOfLines={1} style={styles.product}>
            {booking.product.name}
          </Text>
        </View>
        <View style={styles.side}>
          <Text style={styles.total}>{formatCurrency(booking.offer.total / 100)}</Text>
          <Text style={styles.details}>{`#${booking.id}`}</Text>
        </View>
      </Pressable>
      <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} confirmation={booking.confirmation} />
      {(booking.actions?.includes('APPROVE') || booking.actions?.includes('REJECT')) && <BookingActions booking={booking} />}
    </View>
  );
};

export default BusinessBookingCard;

const styles = StyleSheet.create({
  card: { gap: space(2.5), paddingVertical: space(3.5), borderTopWidth: 1, borderTopColor: colors.line },
  booking: { flexDirection: 'row', gap: space(3) },
  pressed: { opacity: 0.85 },
  main: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.ink },
  product: { color: colors.marine, fontFamily: fonts.sansSemiBold, fontSize: 14 },
  details: { fontFamily: fonts.sans, fontSize: 13, color: colors.muted },
  side: { alignItems: 'flex-end', gap: space(1) },
  total: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
});
