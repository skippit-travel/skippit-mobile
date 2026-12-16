import { useState, type ComponentProps } from 'react';
import { ActivityIndicator, FlatList, Pressable, RefreshControl, StyleSheet, Text, View } from 'react-native';
import useSWR from 'swr';
import { router } from 'expo-router';
import { CloudOff, Sailboat, Search, SearchX, ShipWheel, SlidersHorizontal } from 'lucide-react-native';
import { paths } from '@/actions/paths';
import type { DateRange } from '@/components/general/date-range-calendar';
import { TextLink } from '@/components/general/typography';
import FiltersSheet from '@/components/search/filters-sheet';
import SearchSheet from '@/components/search/search-sheet';
import ResultCard from '@/components/search/result-card';
import useSearchOptions from '@/hooks/use-search-options';
import useSearchResults from '@/hooks/use-search-results';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatLongDate, formatMonthYear, formatTripDates } from '@/utils/date';
import { offerInEuros } from '@/utils/money';
import { activeFilterCount, defaultFilters, isDated, priceBasisOf, searchQuery, type Product } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';
import type PlaceDef from '@/utils/shapes/place-def';
import type { SkipperTeaserDef } from '@/utils/shapes/skipper-def';
import type { YachtTeaserDef } from '@/utils/shapes/yacht-def';

type Card = Omit<ComponentProps<typeof ResultCard>, 'product'> & { id: number };

export default function ExploreScreen() {
  const { t } = useI18n();
  const { languages, categories, reload: reloadOptions } = useSearchOptions();
  const [product, setProduct] = useState<Product>('SKIPPER');
  const [place, setPlace] = useState<PlaceDef | null>(null);
  const [[from, to], setDates] = useState<DateRange>([null, null]);
  const [guests, setGuests] = useState(1);
  const [filters, setFilters] = useState(defaultFilters);
  const [sheet, setSheet] = useState<'search' | 'filters' | null>(null);
  const skipper = product === 'SKIPPER';
  const query = searchQuery({ product, place, from, to, guests, filters });
  const crew = useSearchResults<SkipperTeaserDef>(skipper ? paths.searchCrew : null, query);
  const yachts = useSearchResults<YachtTeaserDef>(skipper ? null : paths.searchYachts, query);
  const results = skipper ? crew : yachts;
  const dated = isDated(from, to);
  const datedYacht = !skipper && dated;
  const { data: nearby } = useSWR<Api.YachtDatesResponse[]>(
    datedYacht && !results.error && results.items?.length === 0 ? [paths.nearbyYachtDates, query] : null
  );
  const filterCount = activeFilterCount(filters, product);
  const priceBasis = priceBasisOf(product, dated);
  const withoutPrice = (current: typeof filters) => ({ ...current, priceFrom: '', priceTo: '' });

  function chooseProduct(next: Product) {
    if (priceBasisOf(next, dated) !== priceBasis) setFilters(withoutPrice);
    setProduct(next);
  }

  function chooseDates(range: DateRange) {
    if (priceBasisOf(product, isDated(...range)) !== priceBasis) setFilters(withoutPrice);
    setDates(range);
  }

  const location = place?.name ?? t('places.anywhere');
  const summary = [from && to ? formatTripDates(from, to) : t('app.search.anyDates'), t('app.guests.count', { smart_count: guests })].join(
    ' · '
  );
  const emptyLabel = skipper
    ? dated
      ? 'public.search.no.result'
      : 'app.search.noSkippers'
    : dated
      ? 'public.search.yachts.unavailable'
      : 'public.search.yachts.none';

  const tripParams = { guests: String(guests), ...(from && to ? { from, to } : {}) };

  const cards = skipper
    ? crew.items?.map((item): Card => ({
        id: item.id,
        photo: item.user?.photo?.large || item.user?.photo?.medium,
        name: item.name,
        details: [
          item.completedTrips
            ? t('BusinessProfileTeaser.completedTrips', { smart_count: item.completedTrips })
            : t('BusinessProfileTeaser.newMember'),
          t('public.search.tile.member.since', { date: formatMonthYear(item.insertedAt) }),
        ].join(' · '),
        offer: offerInEuros(item.offer),
        priceBasis: item.priceBasis,
        onPress: () =>
          router.push({
            pathname: '/profiles/[id]',
            params: { id: item.id, ...tripParams, ...(place ? { place: place.ref } : {}) },
          }),
      }))
    : yachts.items?.map((item): Card => ({
        id: item.id,
        photo: item.image?.large || item.image?.medium,
        name: item.name,
        details: [
          item.category?.name,
          item.maxPersons && t('yacht.capacity.guests', { smart_count: item.maxPersons }),
          item.cabins && t('yacht.capacity.cabins', { smart_count: item.cabins }),
        ]
          .filter(Boolean)
          .join(' · '),
        offer: offerInEuros(item.offer),
        priceBasis: item.priceBasis,
        departures: item.departures?.map(departure => departure.name).join(', '),
        stay: item.stay && { nights: item.stay.nights, offer: offerInEuros(item.stay.offer) },
        onPress: () =>
          router.push({
            pathname: '/yachts/[id]',
            params: { id: item.id, ...tripParams, ...(item.departures?.length === 1 ? { departure: item.departures[0].ref } : {}) },
          }),
      }));

  const products = [
    { value: 'SKIPPER', label: t('home.search.skippers'), Icon: ShipWheel },
    { value: 'YACHT', label: t('home.search.yachts'), Icon: Sailboat },
  ] as const;

  const header = (
    <View style={styles.header}>
      <View accessibilityRole="tablist" accessibilityLabel={t('home.search.product')} style={styles.products}>
        {products.map(({ value, label, Icon }) => {
          const selected = product === value;
          return (
            <Pressable
              key={value}
              accessibilityRole="tab"
              accessibilityLabel={label}
              accessibilityState={{ selected }}
              onPress={() => chooseProduct(value)}
              style={[styles.productButton, selected && styles.productChosen]}
            >
              <Icon size={20} color={selected ? colors.ink : colors.muted} />
              <Text style={[styles.productLabel, selected && styles.productLabelChosen]}>{label}</Text>
            </Pressable>
          );
        })}
      </View>
      <View style={styles.controls}>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('app.search.edit')}
          accessibilityHint={`${location}, ${summary}`}
          onPress={() => setSheet('search')}
          style={({ pressed }) => [styles.search, pressed && styles.pressed]}
        >
          <Search size={22} color={colors.ink} />
          <View style={styles.searchText}>
            <Text numberOfLines={1} style={styles.location}>
              {location}
            </Text>
            <Text style={styles.summary}>{summary}</Text>
          </View>
        </Pressable>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('public.search.filters.toggle')}
          onPress={() => {
            reloadOptions();
            setSheet('filters');
          }}
          style={({ pressed }) => [styles.filters, pressed && styles.pressed]}
        >
          <SlidersHorizontal size={22} color={colors.ink} />
          {filterCount > 0 && (
            <View style={styles.badge}>
              <Text style={styles.badgeText}>{filterCount}</Text>
            </View>
          )}
        </Pressable>
      </View>
    </View>
  );

  const empty = results.isLoading ? (
    <ActivityIndicator color={colors.marine} style={styles.loading} size="large" />
  ) : (
    <View style={styles.empty}>
      {results.error ? (
        <>
          <CloudOff size={32} color={colors.marine} />
          <Text style={styles.emptyText}>{t('app.request.failed')}</Text>
          <TextLink onPress={results.retry}>{t('app.retry')}</TextLink>
        </>
      ) : (
        <>
          <SearchX size={32} color={colors.marine} />
          <Text style={styles.emptyText}>{t(emptyLabel)}</Text>
          {!!nearby?.length && (
            <>
              <Text style={styles.nearby}>{t('public.search.yachts.nearby')}</Text>
              {nearby.map(dates => (
                <TextLink key={dates.from} style={styles.dates} onPress={() => chooseDates([dates.from, dates.to])}>
                  {formatLongDate(dates.from)} – {formatLongDate(dates.to)}
                </TextLink>
              ))}
            </>
          )}
          {dated && (
            <TextLink style={styles.browse} onPress={() => chooseDates([null, null])}>
              {t(filters.priceFrom || filters.priceTo ? 'public.search.yachts.browse.no.price' : 'public.search.yachts.browse')}
            </TextLink>
          )}
        </>
      )}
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
      <SearchSheet
        visible={sheet === 'search'}
        product={product}
        value={{ place, guests, dates: [from, to] }}
        onClose={() => setSheet(null)}
        onApply={next => {
          setPlace(next.place);
          setGuests(next.guests);
          chooseDates(next.dates);
          setSheet(null);
        }}
      />
      <FiltersSheet
        visible={sheet === 'filters'}
        product={product}
        value={filters}
        priceBasis={priceBasis}
        languages={languages}
        categories={categories}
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
  list: { gap: space(6), paddingHorizontal: space(5), paddingBottom: space(6), backgroundColor: colors.white },
  header: { gap: space(4) },
  products: { flexDirection: 'row', gap: space(6), borderBottomWidth: 1, borderBottomColor: colors.line },
  productButton: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(2),
    minHeight: 46,
    borderBottomWidth: 3,
    borderBottomColor: colors.white,
  },
  productChosen: { borderBottomColor: colors.primary },
  productLabel: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.muted },
  productLabelChosen: { color: colors.ink },
  controls: { flexDirection: 'row', gap: space(2.5) },
  search: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    paddingHorizontal: space(3.5),
    paddingVertical: space(2.5),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.panel,
  },
  searchText: { flex: 1 },
  location: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  summary: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  filters: {
    width: 58,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.panel,
  },
  pressed: { backgroundColor: colors.mist },
  badge: {
    position: 'absolute',
    top: -6,
    right: -6,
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
    paddingVertical: space(10),
    borderRadius: radius.panel,
    backgroundColor: colors.mist,
  },
  nearby: { textAlign: 'center', fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink, marginTop: space(2) },
  dates: { textAlign: 'center', backgroundColor: colors.white, borderRadius: radius.control, padding: space(3) },
  browse: { textAlign: 'center', paddingVertical: space(3), textDecorationLine: 'underline' },
  emptyText: { textAlign: 'center', fontFamily: fonts.sans, fontSize: 17, lineHeight: 24, color: colors.muted },
});
