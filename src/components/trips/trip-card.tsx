import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { Anchor, Sailboat } from 'lucide-react-native';
import BookingBadges from '@/components/booking/booking-badges';
import DepartureDate from '@/components/booking/departure-date';
import Avatar from '@/components/general/avatar';
import Button from '@/components/general/button';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatStayDay, formatTripDates } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

const TripCard = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  const { product, companion, departure, conversation, checkInTime } = booking;
  const yacht = product.type === 'YACHT' ? product : companion?.product.type === 'YACHT' ? companion.product : undefined;
  const photo = yacht?.image;
  const name = product.name;
  const openTrip = () => router.push({ pathname: '/trips/[id]', params: { id: String(booking.id) } });
  return (
    <View style={styles.card}>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={`${name} #${booking.id}`}
        onPress={openTrip}
        style={({ pressed }) => pressed && styles.pressed}
      >
        {photo && <Image source={{ uri: photo.medium ?? photo.original }} style={styles.photo} />}
        <View style={styles.body}>
          <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} confirmation={booking.confirmation} />
          <View style={styles.row}>
            <Text style={[styles.dates, styles.flex]}>{formatTripDates(booking.from, booking.to)}</Text>
            <Text style={styles.details}>{`#${booking.id}`}</Text>
          </View>
          {departure && <Text style={styles.place}>{departure.ancestors[0] ?? departure.name}</Text>}
          <View style={styles.row}>
            <Anchor size={16} color={colors.marine} />
            <Text style={[styles.details, styles.flex]}>
              {[departure?.ancestors.length ? departure.name : null, t('BusinessBookingTeaser.guests', { smart_count: booking.guests })]
                .filter(Boolean)
                .join(' · ')}
            </Text>
          </View>
          <View style={styles.row}>
            {product.type === 'SKIPPER' ? (
              <Avatar name={name} photo={product.user?.photo} />
            ) : (
              !photo && <Sailboat color={colors.marine} size={30} />
            )}
            <View style={styles.flex}>
              <Text style={styles.name}>{name}</Text>
              <Text style={styles.details}>{t(product.type === 'SKIPPER' ? 'ProductSummary.skipper' : 'ProductSummary.yacht')}</Text>
            </View>
            <Text style={styles.total}>{formatCurrency(booking.offer.total / 100)}</Text>
          </View>
          {checkInTime && (
            <View style={[styles.row, styles.checkIn]}>
              <DepartureDate date={booking.from} />
              <View style={styles.flex}>
                <Text style={styles.name}>{t('BookRequest.details.checkIn')}</Text>
                <Text style={styles.details}>{formatStayDay(booking.from, checkInTime)}</Text>
              </View>
            </View>
          )}
        </View>
      </Pressable>
      <View style={styles.actions}>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('BookingDetailsContent.trip')}
          style={({ pressed }) => [styles.open, pressed && styles.pressed]}
          onPress={openTrip}
        >
          <Text style={styles.action}>{t('BookingDetailsContent.trip')}</Text>
        </Pressable>
        {conversation && (
          <View style={styles.flex}>
            <Button
              variant="outline"
              label={t('BookingDetailsContent.message')}
              onPress={() => router.push({ pathname: '/messages/[id]', params: { id: String(conversation.id) } })}
            />
          </View>
        )}
      </View>
    </View>
  );
};

export default TripCard;

const styles = StyleSheet.create({
  card: { marginTop: space(3), borderWidth: 1, borderColor: colors.line, borderRadius: space(4), overflow: 'hidden' },
  pressed: { opacity: 0.8 },
  photo: { width: '100%', aspectRatio: 2.3 },
  body: { paddingHorizontal: space(4), paddingVertical: space(3), gap: space(1.5) },
  row: { flexDirection: 'row', alignItems: 'center', gap: space(2) },
  flex: { flex: 1 },
  place: { fontFamily: fonts.display, fontSize: 24, color: colors.ink, letterSpacing: -0.5 },
  name: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.ink },
  dates: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  total: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.ink },
  checkIn: { borderTopColor: colors.line, borderTopWidth: 1, paddingTop: space(2), marginTop: space(1) },
  actions: { flexDirection: 'row', gap: space(3), paddingHorizontal: space(4), paddingBottom: space(4) },
  open: {
    flex: 1,
    minHeight: 48,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.ink,
    borderRadius: radius.control,
  },
  action: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.white },
});
