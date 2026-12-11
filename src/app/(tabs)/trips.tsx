import { ActivityIndicator, StyleSheet } from 'react-native';
import { paths } from '@/actions/paths';
import { useAuthenticated, useIdToken } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import PagedList from '@/components/general/paged-list';
import { Paragraph } from '@/components/general/typography';
import TripCard from '@/components/trips/trip-card';
import useI18n from '@/i18n/use-i18n';
import { colors } from '@/styles/theme';
import type BookingDef from '@/utils/shapes/booking-def';

export default function TripsScreen() {
  const { t } = useI18n();
  const { initialized, isAuthenticated } = useAuthenticated();
  const { id: userId } = useIdToken();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) return <LogInPrompt text={t('app.trips.signed.out')} />;
  return (
    <PagedList<BookingDef>
      key={userId}
      path={paths.userBookings}
      renderItem={booking => <TripCard key={booking.id} booking={booking} />}
      empty={<Paragraph>{t('UserBookingsList.empty')}</Paragraph>}
    />
  );
}

const styles = StyleSheet.create({ loading: { flex: 1 } });
