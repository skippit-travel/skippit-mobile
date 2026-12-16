import { useState } from 'react';
import { Pressable, StyleSheet, Text } from 'react-native';
import { router, Tabs } from 'expo-router';
import { CalendarDays } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import BookingTabs from '@/components/booking/booking-tabs';
import BusinessBookingCard from '@/components/business/business-booking-card';
import PagedList from '@/components/general/paged-list';
import { Heading, Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type BookingDef from '@/utils/shapes/booking-def';
import type { ListingTeaserDef } from '@/utils/shapes/listing-def';
import type PageDef from '@/utils/shapes/page-def';

type Filter = 'pending' | 'current' | 'upcoming' | 'all';

const Availability = () => {
  const { t } = useI18n();
  const { data } = useSWR<PageDef<ListingTeaserDef>>([paths.businessSkippers, { page: 0 }]);
  if (!data?.content.length) return null;
  const label = t('CrewListingTeaser.availability');
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      onPress={() =>
        router.push(
          data.page.totalElements === 1
            ? { pathname: '/business/listings/[id]/availability', params: { id: String(data.content[0].id) } }
            : '/business/listings'
        )
      }
      style={styles.availability}
    >
      <CalendarDays size={16} color={colors.ink} />
      <Text style={styles.label}>{label}</Text>
    </Pressable>
  );
};

export default function DashboardScreen() {
  const { t } = useI18n();
  const [filter, setFilter] = useState<Filter>('pending');
  const { data: requests } = useSWR<PageDef<BookingDef>>([paths.businessBookings, { quickFilter: 'pending', page: 0 }]);
  const count = requests?.page.totalElements;
  return (
    <>
      <Tabs.Screen options={{ headerRight: () => <Availability /> }} />
      <BookingTabs<Filter>
        tabs={[
          {
            value: 'pending',
            label: count ? t('app.dashboard.requestCount', { count }) : t('app.dashboard.requests'),
            accessibilityLabel: t('BusinessBookingsList.filters.pending'),
          },
          { value: 'current', label: t('app.dashboard.current.tab'), accessibilityLabel: t('BusinessBookingsList.filters.current') },
          { value: 'upcoming', label: t('BusinessBookingsList.filters.upcoming') },
          { value: 'all', label: t('BusinessBookingsList.filters.all') },
        ]}
        selected={filter}
        onSelect={setFilter}
      />
      <PagedList<BookingDef>
        key={filter}
        path={paths.businessBookings}
        query={{ quickFilter: filter }}
        header={<Heading style={styles.heading}>{t(`app.dashboard.${filter}`)}</Heading>}
        renderItem={booking => <BusinessBookingCard key={booking.id} booking={booking} />}
        empty={<Paragraph>{t('BusinessBookingsList.empty')}</Paragraph>}
      />
    </>
  );
}

const styles = StyleSheet.create({
  heading: { fontSize: 19, lineHeight: 26, paddingVertical: space(4) },
  availability: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(2),
    marginRight: space(5),
    borderRadius: radius.control,
    borderWidth: 1,
    borderColor: colors.line,
    paddingHorizontal: space(3),
    minHeight: 44,
  },
  label: { color: colors.ink, fontFamily: fonts.sansBold, fontSize: 14 },
});
