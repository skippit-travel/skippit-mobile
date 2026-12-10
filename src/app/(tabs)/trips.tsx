import { useState } from 'react';
import { ActivityIndicator, FlatList, RefreshControl, ScrollView, StyleSheet, View } from 'react-native';
import { useAuthenticated, useIdToken } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import { Paragraph, TextLink } from '@/components/general/typography';
import TripCard from '@/components/trips/trip-card';
import useTripsPage, { refreshTrips } from '@/hooks/use-trips-page';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

const TripsPage = ({ page }: { page: number }) => {
  const { t } = useI18n();
  const { data, error, mutate } = useTripsPage(page);
  if (data) return data.content.map(booking => <TripCard key={booking.id} booking={booking} />);
  if (!error) return <ActivityIndicator color={colors.primary} style={styles.more} />;
  return (
    <View style={styles.more}>
      <Paragraph>{t('app.request.failed')}</Paragraph>
      <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
    </View>
  );
};

const TripsList = () => {
  const { t } = useI18n();
  const [pages, setPages] = useState(1);
  const [refreshing, setRefreshing] = useState(false);
  const { data: first, error, mutate } = useTripsPage(0);
  const { data: last } = useTripsPage(pages - 1);
  const hasMore = !!last && last.page.number < last.page.totalPages - 1;

  async function onRefresh() {
    setRefreshing(true);
    try {
      await refreshTrips();
    } finally {
      setRefreshing(false);
    }
  }

  if (!first && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!first) {
    return (
      <View style={styles.message}>
        <Paragraph>{t('app.request.failed')}</Paragraph>
        <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
      </View>
    );
  }
  const refreshControl = <RefreshControl refreshing={refreshing} onRefresh={onRefresh} colors={[colors.primary]} />;
  const refreshFailed = error && (
    <View style={styles.more}>
      <Paragraph>{t('app.request.failed')}</Paragraph>
      <TextLink onPress={() => refreshTrips()}>{t('app.retry')}</TextLink>
    </View>
  );
  if (!first.content.length) {
    return (
      <ScrollView contentContainerStyle={styles.message} refreshControl={refreshControl}>
        {refreshFailed}
        <Paragraph>{t('UserBookingsList.empty')}</Paragraph>
      </ScrollView>
    );
  }
  return (
    <FlatList
      data={Array.from({ length: pages }, (_, page) => page)}
      keyExtractor={page => String(page)}
      renderItem={({ item }) => <TripsPage page={item} />}
      onEndReached={() => {
        if (hasMore) setPages(pages + 1);
      }}
      onEndReachedThreshold={0.5}
      refreshControl={refreshControl}
      ListHeaderComponent={refreshFailed}
      contentContainerStyle={styles.list}
    />
  );
};

export default function TripsScreen() {
  const { t } = useI18n();
  const { initialized, isAuthenticated } = useAuthenticated();
  const { id: userId } = useIdToken();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) return <LogInPrompt text={t('app.trips.signed.out')} />;
  return <TripsList key={userId} />;
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { gap: space(4), padding: space(5) },
  list: { paddingHorizontal: space(5), paddingBottom: space(6) },
  more: { gap: space(2), paddingVertical: space(4) },
});
