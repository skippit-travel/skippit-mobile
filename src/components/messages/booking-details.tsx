import { ScrollView, StyleSheet, View } from 'react-native';
import { router } from 'expo-router';
import BookingBadges from '@/components/booking/booking-badges';
import ProductSummary from '@/components/booking/product-summary';
import BookingActions from '@/components/business/booking-actions';
import { Heading, TextLink } from '@/components/general/typography';
import FactList from '@/components/product/fact-list';
import OfferBreakdown from '@/components/product/offer-breakdown';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { formatStayDay } from '@/utils/date';
import { placeLabel } from '@/utils/place';
import { offerInEuros } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

type Props = { booking: BookingDef; me: number; onLeave: () => void };

const BookingDetails = ({ booking, me, onLeave }: Props) => {
  const { t } = useI18n();
  const isClient = booking.user?.id === me;
  const offer = offerInEuros(booking.offer);
  return (
    <ScrollView contentContainerStyle={styles.scroll}>
      <View style={styles.header}>
        <Heading style={styles.title}>{t('BookingDetailsSide.booking', { bookingId: booking.id })}</Heading>
        <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} confirmation={booking.confirmation} />
        <ProductSummary
          product={booking.product}
          query={{ from: booking.from, to: booking.to, guests: String(booking.guests), departure: booking.departure?.ref }}
          onOpen={onLeave}
        />
        {!isClient && <BookingActions booking={booking} />}
      </View>
      <ProductSection>
        <FactList
          facts={[
            { label: t('BookRequest.details.checkIn'), value: formatStayDay(booking.from, booking.checkInTime) },
            { label: t('BookRequest.details.checkOut'), value: formatStayDay(booking.to, booking.checkOutTime) },
            { label: t('BookRequest.details.departure'), value: booking.departure && placeLabel(booking.departure) },
            { label: t('BookRequest.details.guests'), value: booking.guests },
          ]}
        />
      </ProductSection>
      {offer && (
        <ProductSection title={t('OverviewOffer.offer')}>
          <OfferBreakdown from={booking.from} to={booking.to} offer={offer} />
        </ProductSection>
      )}
      <TextLink
        accessibilityLabel={t('BookingDetails.view')}
        onPress={() => {
          onLeave();
          const params = { id: String(booking.id) };
          router.push(isClient ? { pathname: '/trips/[id]', params } : { pathname: '/business/bookings/[id]', params });
        }}
        style={styles.view}
      >
        {t('BookingDetails.view')}
      </TextLink>
    </ScrollView>
  );
};

export default BookingDetails;

const styles = StyleSheet.create({
  scroll: { paddingHorizontal: space(5), paddingTop: space(4), paddingBottom: space(8) },
  header: { gap: space(4), paddingBottom: space(6) },
  title: { fontSize: 22, lineHeight: 28 },
  view: { marginTop: space(6) },
});
