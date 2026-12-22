import { useState, type ReactNode } from 'react';
import { ActivityIndicator, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import useSWR from 'swr';
import { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshBooking, refreshTrip } from '@/actions/refresh';
import BookingBadges from '@/components/booking/booking-badges';
import CancellationPolicy from '@/components/booking/cancellation-policy';
import CompanionBooking from '@/components/booking/companion-booking';
import ProductSummary from '@/components/booking/product-summary';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import RequestFailed from '@/components/general/request-failed';
import { Heading } from '@/components/general/typography';
import FactList from '@/components/product/fact-list';
import OfferBreakdown from '@/components/product/offer-breakdown';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatLongDate, formatMoment, formatStayDay } from '@/utils/date';
import { offerInEuros } from '@/utils/money';
import { placeLabel } from '@/utils/place';
import type BookingDef from '@/utils/shapes/booking-def';

type Props = { id: string; path: string; notFound: ReactNode; children?: (booking: BookingDef) => ReactNode };

const BookingScreen = ({ id, path, notFound, children }: Props) => {
  const { t } = useI18n();
  const { data: booking, error, mutate } = useSWR<BookingDef, Error>(path);
  const [refreshing, setRefreshing] = useState(false);

  async function onRefresh() {
    setRefreshing(true);
    try {
      await (booking ? refreshTrip(booking) : refreshBooking(id));
    } finally {
      setRefreshing(false);
    }
  }

  if (!booking && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!booking) {
    if (error instanceof ApiError && error.status === 404) return notFound;
    return <RequestFailed onRetry={() => mutate()} style={styles.message} />;
  }

  const isClient = path === paths.booking(id);
  const paymentDueText = () => {
    if (!isClient) return 'PaymentDue.host';
    return booking.companion?.endsWithThisBooking ? 'PaymentDue.trip' : 'PaymentDue';
  };
  const offer = offerInEuros(booking.offer);
  return (
    <ScrollView
      contentContainerStyle={styles.scroll}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} colors={[colors.primary]} />}
    >
      <View style={styles.header}>
        {error && <RequestFailed onRetry={() => mutate()} />}
        <Heading>{t('BookingDetailsSide.booking', { bookingId: booking.id })}</Heading>
        <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} confirmation={booking.confirmation} />
        <Alert tone="error" messages={booking.paymentDueAt ? [t(paymentDueText(), { date: formatMoment(booking.paymentDueAt) })] : []} />
        {children?.(booking)}
        <ProductSummary
          product={booking.product}
          query={{ from: booking.from, to: booking.to, guests: String(booking.guests), departure: booking.departure?.ref }}
        />
        {booking.conversation && (
          <Button
            variant="outline"
            label={t('BookingDetailsContent.message')}
            onPress={() => router.push({ pathname: '/messages/[id]', params: { id: String(booking.conversation?.id) } })}
          />
        )}
      </View>
      {booking.companion && <CompanionBooking companion={booking.companion} isClient={isClient} />}
      <ProductSection title={t('BookingDetailsContent.trip')}>
        <FactList
          facts={[
            { label: t('BookRequest.details.checkIn'), value: formatStayDay(booking.from, booking.checkInTime) },
            { label: t('BookRequest.details.checkOut'), value: formatStayDay(booking.to, booking.checkOutTime) },
            { label: t('BookRequest.details.departure'), value: booking.departure && placeLabel(booking.departure) },
            { label: t('BookRequest.details.guests'), value: booking.guests },
            { label: t('BookingDetailsContent.booking.date'), value: formatLongDate(booking.insertedAt.slice(0, 10)) },
          ]}
        />
      </ProductSection>
      {booking.cancellation && (
        <ProductSection title={t('BookRequest.cancellation.title')}>
          <Text style={styles.season}>
            {t(booking.isHighSeason ? 'BookingDetailsContent.season.high' : 'BookingDetailsContent.season.low')}
          </Text>
          <CancellationPolicy cancellation={booking.cancellation} />
        </ProductSection>
      )}
      {offer && (
        <ProductSection title={t('OverviewOffer.offer')}>
          <OfferBreakdown from={booking.from} to={booking.to} offer={offer} breakdown={booking.breakdown} />
        </ProductSection>
      )}
    </ScrollView>
  );
};

export default BookingScreen;

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { gap: space(2), padding: space(5) },
  scroll: { paddingHorizontal: space(5), paddingTop: space(2), paddingBottom: space(6) },
  header: { gap: space(4), paddingBottom: space(6) },
  season: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
});
