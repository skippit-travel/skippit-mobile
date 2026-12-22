import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import { CircleAlert, CircleCheck } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatCurrency, paysForTrip } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

export default function BookSuccessScreen() {
  const { t } = useI18n();
  const { bookingId } = useLocalSearchParams<{ bookingId: string }>();
  const { initialized, isAuthenticated } = useAuthenticated();
  const { data: booking, error, mutate } = useSWR<BookingDef, Error>(isAuthenticated ? paths.booking(bookingId) : null);

  function onView() {
    router.dismissAll();
    router.navigate('/trips');
    router.push({ pathname: '/trips/[id]', params: { id: bookingId } });
  }

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) return <LogInPrompt text={t('app.trips.signed.out')} redirect={`/book/success?bookingId=${bookingId}`} />;
  if (!booking && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!booking) {
    return (
      <View style={styles.screen}>
        <Paragraph>{t('app.request.failed')}</Paragraph>
        <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
      </View>
    );
  }

  const { companion } = booking;
  const undecidedTrip = companion?.endsWithThisBooking && [booking, companion].some(side => side.bookStatus === 'APPROVAL_PENDING');
  const failed = booking.confirmation === 'FAILED' || booking.confirmation === 'CANCELED';
  const successTexts = () => {
    if (failed) return 'BookSuccess.failed';
    if (booking.bookStatus !== 'APPROVED' || undecidedTrip) return 'BookSuccess';
    return booking.confirmation === 'PENDING' || companion?.endsWithThisBooking ? 'BookSuccess.pending' : 'BookSuccess.confirmed';
  };
  const texts = successTexts();
  const Icon = failed ? CircleAlert : CircleCheck;
  return (
    <View style={styles.screen}>
      <Icon size={48} color={failed ? colors.danger : colors.primary} />
      <Heading>{t(`${texts}.title`)}</Heading>
      <Paragraph>{t(undecidedTrip && texts === 'BookSuccess' ? 'BookSuccess.trip.description' : `${texts}.description`)}</Paragraph>
      <View style={styles.summary}>
        <View style={styles.row}>
          <Text style={styles.label}>{t('BookSuccess.booking')}</Text>
          <Text style={styles.value}>{companion && paysForTrip(booking) ? `#${booking.id}, #${companion.id}` : `#${booking.id}`}</Text>
        </View>
        <View style={styles.row}>
          <Text style={styles.label}>{t('BookSuccess.amount')}</Text>
          <Text style={styles.value}>{formatCurrency((booking.paymentTotal ?? booking.offer.total) / 100)}</Text>
        </View>
      </View>
      <Button label={t('BookSuccess.view')} onPress={onView} />
    </View>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { flex: 1, gap: space(4), padding: space(5), backgroundColor: colors.white },
  summary: { gap: space(2), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  row: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4) },
  label: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  value: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
});
