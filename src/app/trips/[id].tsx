import { useState } from 'react';
import { ActivityIndicator, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import useSWR from 'swr';
import { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import BookingBadges from '@/components/booking/booking-badges';
import CancellationPolicy from '@/components/booking/cancellation-policy';
import ProductSummary from '@/components/booking/product-summary';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import FactList from '@/components/product/fact-list';
import OfferBreakdown from '@/components/product/offer-breakdown';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatLongDate } from '@/utils/date';
import { offerInEuros } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

export default function TripScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { initialized, isAuthenticated } = useAuthenticated();
  const { data: booking, error, mutate } = useSWR<BookingDef, Error>(isAuthenticated ? paths.booking(id) : null);
  const [refreshing, setRefreshing] = useState(false);

  async function onRefresh() {
    setRefreshing(true);
    try {
      await mutate();
    } finally {
      setRefreshing(false);
    }
  }

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) {
    return (
      <View style={styles.message}>
        <Paragraph>{t('app.trips.signed.out')}</Paragraph>
        <Button
          label={t('header.login')}
          onPress={() => router.push({ pathname: '/auth/login', params: { redirect: `/trips/${id}` } })}
        />
      </View>
    );
  }
  if (!booking && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!booking) {
    if (error instanceof ApiError && error.status === 404) return <Paragraph style={styles.message}>{t('app.trip.not.found')}</Paragraph>;
    return (
      <View style={styles.message}>
        <Paragraph>{t('app.request.failed')}</Paragraph>
        <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
      </View>
    );
  }

  const offer = offerInEuros(booking.offer);
  return (
    <ScrollView
      contentContainerStyle={styles.scroll}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} colors={[colors.primary]} />}
    >
      <View style={styles.header}>
        <Heading>{t('BookingDetailsSide.booking', { bookingId: booking.id })}</Heading>
        <BookingBadges bookStatus={booking.bookStatus} paymentStatus={booking.paymentStatus} />
        <ProductSummary product={booking.product} from={booking.from} to={booking.to} />
      </View>
      <ProductSection title={t('BookingDetailsContent.trip')}>
        <FactList
          facts={[
            { label: t('BookRequest.details.checkIn'), value: formatLongDate(booking.from) },
            { label: t('BookRequest.details.checkOut'), value: formatLongDate(booking.to) },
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
          <OfferBreakdown from={booking.from} to={booking.to} offer={offer} />
        </ProductSection>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { gap: space(4), padding: space(5) },
  scroll: { paddingHorizontal: space(5), paddingTop: space(2), paddingBottom: space(6) },
  header: { gap: space(4), paddingBottom: space(6) },
  season: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
});
