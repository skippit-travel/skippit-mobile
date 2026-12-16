import { useState } from 'react';
import { ActivityIndicator, FlatList, StyleSheet } from 'react-native';
import { Tabs } from 'expo-router';
import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import BookingTabs from '@/components/booking/booking-tabs';
import PagedList from '@/components/general/paged-list';
import RequestFailed from '@/components/general/request-failed';
import { Paragraph } from '@/components/general/typography';
import TripCard from '@/components/trips/trip-card';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';
import { todayIso } from '@/utils/date';
import type BookingDef from '@/utils/shapes/booking-def';
import type PageDef from '@/utils/shapes/page-def';

type Filter = 'all' | 'upcoming' | 'past' | 'cancelled';

async function loadHistory() {
  const bookings: BookingDef[] = [];
  for (let page = 0; ; page++) {
    const data = await api.get<PageDef<BookingDef>>(paths.userBookings, { page, size: 100 });
    bookings.push(...data.content);
    if (page + 1 >= data.page.totalPages) return bookings;
  }
}

function FilteredTrips({ filter }: { filter: Exclude<Filter, 'all'> }) {
  const { t } = useI18n();
  const { data, error, mutate, isValidating } = useSWR([paths.userBookings, 'history'], loadHistory);
  if (!data && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  const today = todayIso();
  const trips = data?.filter(booking => {
    if (filter === 'cancelled') return booking.bookStatus === 'CANCELED';
    if (booking.bookStatus === 'CANCELED' || booking.bookStatus === 'REJECTED' || booking.confirmation === 'FAILED') return false;
    return filter === 'past' ? booking.to < today : booking.to >= today;
  });
  return (
    <FlatList
      data={trips}
      keyExtractor={booking => String(booking.id)}
      renderItem={({ item }) => <TripCard booking={item} />}
      contentContainerStyle={styles.list}
      refreshing={!!data && isValidating}
      onRefresh={() => mutate()}
      ListHeaderComponent={error ? <RequestFailed style={styles.message} onRetry={() => mutate()} /> : undefined}
      ListEmptyComponent={error ? undefined : <Paragraph style={styles.message}>{t(`app.trips.empty.${filter}`)}</Paragraph>}
    />
  );
}

function Trips() {
  const { t } = useI18n();
  const [filter, setFilter] = useState<Filter>('all');
  return (
    <>
      <Tabs.Screen options={{ headerTitle: t('app.trips.title') }} />
      <BookingTabs<Filter>
        tabs={[
          { value: 'all', label: t('options.all') },
          { value: 'upcoming', label: t('BusinessBookingsList.filters.upcoming') },
          { value: 'past', label: t('app.trips.past') },
          { value: 'cancelled', label: t('CANCELED') },
        ]}
        selected={filter}
        onSelect={setFilter}
      />
      {filter === 'all' ? (
        <PagedList<BookingDef>
          path={paths.userBookings}
          renderItem={booking => <TripCard key={booking.id} booking={booking} />}
          empty={<Paragraph>{t('UserBookingsList.empty')}</Paragraph>}
        />
      ) : (
        <FilteredTrips key={filter} filter={filter} />
      )}
    </>
  );
}

export default function TripsScreen() {
  const { t } = useI18n();
  const { initialized, userId } = useAuthenticated();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (userId === undefined) return <LogInPrompt text={t('app.trips.signed.out')} />;
  return <Trips key={userId} />;
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  list: { paddingHorizontal: space(5), paddingBottom: space(6) },
  message: { marginTop: space(5) },
});
