import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { CircleUser, Sailboat } from 'lucide-react-native';
import BookingBadges from '@/components/booking/booking-badges';
import { productThumbnail } from '@/components/booking/product-summary';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatTripDates } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

const TripCard = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  const photo = productThumbnail(booking.product);
  const Placeholder = booking.product.type === 'SKIPPER' ? CircleUser : Sailboat;
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={`${booking.product.name} #${booking.id}`}
      onPress={() => router.push({ pathname: '/trips/[id]', params: { id: String(booking.id) } })}
      style={({ pressed }) => [styles.card, pressed && styles.pressed]}
    >
      <View style={styles.photo}>
        {photo ? <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} /> : <Placeholder size={28} color={colors.muted} />}
      </View>
      <View style={styles.main}>
        <Text numberOfLines={1} style={styles.name}>
          {booking.product.name}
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
        <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} confirmation={booking.confirmation} />
      </View>
      <View style={styles.side}>
        <Text style={styles.total}>{formatCurrency(booking.offer.total / 100)}</Text>
        <Text style={styles.details}>{`#${booking.id}`}</Text>
      </View>
    </Pressable>
  );
};

export default TripCard;

const styles = StyleSheet.create({
  card: { flexDirection: 'row', gap: space(3), paddingVertical: space(4), borderBottomWidth: 1, borderBottomColor: colors.line },
  pressed: { opacity: 0.85 },
  photo: {
    width: 64,
    height: 64,
    overflow: 'hidden',
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.control,
    backgroundColor: colors.tint,
  },
  main: { flex: 1, gap: space(1.5) },
  name: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  side: { alignItems: 'flex-end', gap: space(1) },
  total: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
});
