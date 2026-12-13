import { ActivityIndicator, StyleSheet } from 'react-native';
import { Redirect, useLocalSearchParams } from 'expo-router';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import BookingScreen from '@/components/booking/booking-screen';
import TripActions from '@/components/booking/trip-actions';
import { Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

export default function TripScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { initialized, isAuthenticated, authorities } = useAuthenticated();

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) return <LogInPrompt text={t('app.trips.signed.out')} redirect={`/trips/${id}`} />;
  return (
    <BookingScreen
      id={id}
      path={paths.booking(id)}
      notFound={
        // a booking push reaches the listing's owner too, whose bookings are not trips
        authorities.includes('BUSINESS_AUTHORITY') ? (
          <Redirect href={{ pathname: '/business/bookings/[id]', params: { id } }} withAnchor />
        ) : (
          <Paragraph style={styles.message}>{t('app.trip.not.found')}</Paragraph>
        )
      }
    >
      {booking => <TripActions booking={booking} />}
    </BookingScreen>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { padding: space(5) },
});
