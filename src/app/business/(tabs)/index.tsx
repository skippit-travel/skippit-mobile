import { useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { paths } from '@/actions/paths';
import BusinessBookingCard from '@/components/business/business-booking-card';
import PagedList from '@/components/general/paged-list';
import { Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import type BookingDef from '@/utils/shapes/booking-def';

const filters = ['pending', 'current', 'upcoming', 'all'] as const;

export default function DashboardScreen() {
  const { t } = useI18n();
  const [filter, setFilter] = useState<(typeof filters)[number]>('pending');
  return (
    <>
      <View>
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.filters}>
          {filters.map(item => {
            const label = t(`BusinessBookingsList.filters.${item}`);
            const selected = item === filter;
            return (
              <Pressable
                key={item}
                accessibilityRole="button"
                accessibilityLabel={label}
                accessibilityState={{ selected }}
                onPress={() => setFilter(item)}
                style={[styles.filter, selected && styles.chosen]}
              >
                <Text style={[styles.label, selected && styles.chosenLabel]}>{label}</Text>
              </Pressable>
            );
          })}
        </ScrollView>
      </View>
      <PagedList<BookingDef>
        key={filter}
        path={paths.businessBookings}
        query={{ quickFilter: filter }}
        renderItem={booking => <BusinessBookingCard key={booking.id} booking={booking} />}
        empty={<Paragraph>{t('BusinessBookingsList.empty')}</Paragraph>}
      />
    </>
  );
}

const styles = StyleSheet.create({
  filters: { gap: space(2), paddingHorizontal: space(5), paddingVertical: space(3) },
  filter: { paddingHorizontal: space(4), paddingVertical: space(2.5), borderRadius: 999, borderWidth: 1, borderColor: colors.line },
  chosen: { borderColor: colors.ink, backgroundColor: colors.ink },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  chosenLabel: { color: colors.white },
});
