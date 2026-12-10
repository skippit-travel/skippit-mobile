import { useState } from 'react';
import { ActivityIndicator, FlatList, Pressable, RefreshControl, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { SlidersHorizontal } from 'lucide-react-native';
import { paths } from '@/actions/paths';
import type { DateRange } from '@/components/general/date-range-calendar';
import DatesSheet from '@/components/general/dates-sheet';
import FieldButton from '@/components/general/field-button';
import GuestsField from '@/components/general/guests-field';
import { TextLink } from '@/components/general/typography';
import FiltersSheet from '@/components/search/filters-sheet';
import LocationSheet from '@/components/search/location-sheet';
import ResultCard from '@/components/search/result-card';
import useSearchOptions from '@/hooks/use-search-options';
import useSearchResults from '@/hooks/use-search-results';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatMonthYear, formatShortDate } from '@/utils/date';
import { offerInEuros } from '@/utils/money';
import { activeFilterCount, defaultFilters, searchQuery, type Option, type Product } from '@/utils/search';
import type OfferDef from '@/utils/shapes/offer-def';
import type { SkipperTeaserDef } from '@/utils/shapes/skipper-def';
import type { YachtTeaserDef } from '@/utils/shapes/yacht-def';

type Sheet = 'where' | 'dates' | 'filters';
type Card = { id: number; photo?: string; name: string; details?: string; offer: OfferDef | null; onPress: () => void };

export default function ExploreScreen() {
  const { t } = useI18n();
  const { locations, languages, reload: reloadOptions } = useSearchOptions();
  const [product, setProduct] = useState<Product>('SKIPPER');
  const [location, setLocation] = useState<Option | null>(null);
  const [[from, to], setDates] = useState<DateRange>([null, null]);
  const [guests, setGuests] = useState(1);
  const [filters, setFilters] = useState(defaultFilters);
  const [sheet, setSheet] = useState<Sheet | null>(null);
  const skipper = product === 'SKIPPER';
  const query = searchQuery({ product, location, from, to, filters });
  const crew = useSearchResults<SkipperTeaserDef>(skipper ? paths.searchCrew : null, query);
  const yachts = useSearchResults<YachtTeaserDef>(skipper ? null : paths.searchYachts, query);
  const results = skipper ? crew : yachts;
  const filterCount = activeFilterCount(filters, product);
  function openOptionsSheet(next: Sheet) {
    reloadOptions();
    setSheet(next);
  }

  const tripParams = { guests: String(guests), ...(from && to ? { from, to } : {}) };

  const cards = skipper
    ? crew.items?.map((item): Card => ({
        id: item.id,
        photo: item.user?.photo?.medium,
        name: item.name,
        details: [
          item.completedTrips
            ? t('BusinessProfileTeaser.completedTrips', { smart_count: item.completedTrips })
            : t('BusinessProfileTeaser.newMember'),
          t('public.search.tile.member.since', { date: formatMonthYear(item.insertedAt) }),
        ].join(' · '),
        offer: offerInEuros(item.offer),
        onPress: () =>
          router.push({
            pathname: '/profiles/[id]',
            params: { id: item.id, ...tripParams, ...(location ? { departure: location.value } : {}) },
          }),
      }))
    : yachts.items?.map((item): Card => ({
        id: item.id,
        photo: item.image?.medium,
        name: item.name,
        offer: offerInEuros(item.offer),
        onPress: () => router.push({ pathname: '/yachts/[id]', params: { id: item.id, ...tripParams } }),
      }));

  const products: { value: Product; label: string }[] = [
    { value: 'SKIPPER', label: t('home.search.skippers') },
    { value: 'YACHT', label: t('home.search.yachts') },
  ];

  const header = (
    <View style={styles.header}>
      <View accessibilityRole="radiogroup" accessibilityLabel={t('home.search.product')} style={styles.products}>
        {products.map(item => (
          <Pressable
            key={item.value}
            accessibilityRole="button"
            accessibilityLabel={item.label}
            accessibilityState={{ selected: product === item.value }}
            onPress={() => setProduct(item.value)}
            style={[styles.productButton, product === item.value && styles.productChosen]}
          >
            <Text style={[styles.productLabel, product === item.value && styles.productLabelChosen]}>{item.label}</Text>
          </Pressable>
        ))}
      </View>
      <View style={styles.form}>
        <FieldButton
          label={t('public.search.filters.location')}
          value={location?.label}
          placeholder={t('home.search.where.placeholder')}
          onPress={() => openOptionsSheet('where')}
          style={styles.divided}
        />
        <View style={[styles.row, styles.divided]}>
          <FieldButton
            label={t('public.search.filters.check-in')}
            value={from && formatShortDate(from)}
            placeholder={t('home.search.date.placeholder')}
            onPress={() => setSheet('dates')}
            style={styles.dividedRight}
          />
          <FieldButton
            label={t('public.search.filters.check-out')}
            value={to && formatShortDate(to)}
            placeholder={t('home.search.date.placeholder')}
            onPress={() => setSheet('dates')}
          />
        </View>
        <GuestsField value={guests} onChange={setGuests} />
      </View>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('public.search.filters.toggle')}
        onPress={() => openOptionsSheet('filters')}
        style={({ pressed }) => [styles.filters, pressed && styles.filtersPressed]}
      >
        <SlidersHorizontal size={18} color={colors.ink} />
        <Text style={styles.filtersLabel}>{t('public.search.filters.toggle')}</Text>
        {filterCount > 0 && (
          <View style={styles.badge}>
            <Text style={styles.badgeText}>{filterCount}</Text>
          </View>
        )}
      </Pressable>
    </View>
  );

  const empty = results.isLoading ? (
    <ActivityIndicator color={colors.primary} style={styles.loading} />
  ) : (
    <View style={styles.empty}>
      <Text style={styles.emptyText}>{results.error ? t('app.request.failed') : t('public.search.no.result')}</Text>
      {results.error && <TextLink onPress={results.retry}>{t('app.retry')}</TextLink>}
    </View>
  );

  const footer = results.loadingMore ? (
    <ActivityIndicator color={colors.primary} style={styles.loading} />
  ) : results.error && cards?.length ? (
    <View style={styles.empty}>
      <Text style={styles.emptyText}>{t('app.request.failed')}</Text>
      <TextLink onPress={results.retry}>{t('app.retry')}</TextLink>
    </View>
  ) : undefined;

  return (
    <>
      <FlatList
        data={cards ?? []}
        keyExtractor={card => String(card.id)}
        ListHeaderComponent={header}
        ListEmptyComponent={empty}
        ListFooterComponent={footer}
        renderItem={({ item }) => <ResultCard product={product} {...item} />}
        contentContainerStyle={styles.list}
        onEndReached={results.loadMore}
        onEndReachedThreshold={0.5}
        refreshControl={<RefreshControl refreshing={results.refreshing} onRefresh={results.refresh} colors={[colors.primary]} />}
      />
      <LocationSheet
        visible={sheet === 'where'}
        title={t('public.search.filters.location')}
        options={locations}
        value={location}
        anyLabel={t('public.search.filters.location.any')}
        onClose={() => setSheet(null)}
        onChange={option => {
          setLocation(option);
          setSheet(null);
        }}
      />
      <DatesSheet
        visible={sheet === 'dates'}
        value={[from, to]}
        onClose={() => setSheet(null)}
        onApply={range => {
          setDates(range);
          setSheet(null);
        }}
      />
      <FiltersSheet
        visible={sheet === 'filters'}
        product={product}
        value={filters}
        languages={languages}
        onClose={() => setSheet(null)}
        onApply={next => {
          setFilters(next);
          setSheet(null);
        }}
      />
    </>
  );
}

const styles = StyleSheet.create({
  list: { gap: space(8), padding: space(5), backgroundColor: colors.white },
  header: { gap: space(4) },
  products: { flexDirection: 'row', alignSelf: 'flex-start', padding: space(1), borderRadius: 999, backgroundColor: colors.tint },
  productButton: { paddingHorizontal: space(5), paddingVertical: space(2), borderRadius: 999 },
  productChosen: { backgroundColor: colors.white },
  productLabel: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.muted },
  productLabelChosen: { color: colors.ink },
  form: { overflow: 'hidden', borderWidth: 1, borderColor: colors.line, borderRadius: radius.control },
  row: { flexDirection: 'row' },
  divided: { borderBottomWidth: 1, borderBottomColor: colors.line },
  dividedRight: { borderRightWidth: 1, borderRightColor: colors.line },
  filters: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: space(2),
    height: 44,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
  },
  filtersPressed: { backgroundColor: colors.tint },
  filtersLabel: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  badge: {
    minWidth: 22,
    height: 22,
    borderRadius: 11,
    paddingHorizontal: space(1.5),
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  badgeText: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.white },
  loading: { padding: space(6) },
  empty: {
    alignItems: 'center',
    gap: space(2),
    paddingHorizontal: space(6),
    paddingVertical: space(16),
    borderRadius: radius.panel,
    backgroundColor: colors.tint,
  },
  emptyText: { textAlign: 'center', fontFamily: fonts.sans, fontSize: 17, lineHeight: 24, color: colors.muted },
});
