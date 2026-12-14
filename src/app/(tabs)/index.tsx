import { useState } from 'react';
import { ActivityIndicator, FlatList, Pressable, RefreshControl, StyleSheet, Text, View } from 'react-native';
import useSWR from 'swr';
import { router } from 'expo-router';
import { SlidersHorizontal } from 'lucide-react-native';
import { paths } from '@/actions/paths';
import type { DateRange } from '@/components/general/date-range-calendar';
import DatesSheet from '@/components/general/dates-sheet';
import FieldButton from '@/components/general/field-button';
import GuestsField from '@/components/general/guests-field';
import { TextLink } from '@/components/general/typography';
import FiltersSheet from '@/components/search/filters-sheet';
import PlaceSearchSheet from '@/components/search/place-search-sheet';
import ResultCard from '@/components/search/result-card';
import useSearchOptions from '@/hooks/use-search-options';
import useSearchResults from '@/hooks/use-search-results';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatLongDate, formatMonthYear, formatShortDate } from '@/utils/date';
import { offerInEuros } from '@/utils/money';
import { activeFilterCount, defaultFilters, isDated, priceBasisOf, searchQuery, type Product } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';
import type PlaceDef from '@/utils/shapes/place-def';
import type OfferDef from '@/utils/shapes/offer-def';
import type { SkipperTeaserDef } from '@/utils/shapes/skipper-def';
import type { YachtTeaserDef } from '@/utils/shapes/yacht-def';

type Sheet = 'where' | 'dates' | 'filters';
type Card = {
  id: number;
  photo?: string;
  name: string;
  details?: string;
  offer: OfferDef | null;
  priceBasis?: Api.PriceBasis;
  stay?: { nights: number; offer: OfferDef | null };
  onPress: () => void;
};

export default function ExploreScreen() {
  const { t } = useI18n();
  const { languages, categories, reload: reloadOptions } = useSearchOptions();
  const [product, setProduct] = useState<Product>('SKIPPER');
  const [place, setPlace] = useState<PlaceDef | null>(null);
  const [[from, to], setDates] = useState<DateRange>([null, null]);
  const [guests, setGuests] = useState(1);
  const [filters, setFilters] = useState(defaultFilters);
  const [sheet, setSheet] = useState<Sheet | null>(null);
  const skipper = product === 'SKIPPER';
  const query = searchQuery({ product, place, from, to, guests, filters });
  const crew = useSearchResults<SkipperTeaserDef>(skipper ? paths.searchCrew : null, query);
  const yachts = useSearchResults<YachtTeaserDef>(skipper ? null : paths.searchYachts, query);
  const results = skipper ? crew : yachts;
  const datedYacht = !skipper && isDated(from, to);
  const { data: nearby } = useSWR<Api.YachtDatesResponse[]>(
    datedYacht && !results.error && results.items?.length === 0 ? [paths.nearbyYachtDates, query] : null
  );
  const filterCount = activeFilterCount(filters, product);
  const priceBasis = priceBasisOf(product, isDated(from, to));
  const withoutPrice = (current: typeof filters) => ({ ...current, priceFrom: '', priceTo: '' });

  function chooseProduct(next: Product) {
    if (priceBasisOf(next, isDated(from, to)) !== priceBasis) setFilters(withoutPrice);
    setProduct(next);
  }

  function chooseDates(range: DateRange) {
    if (priceBasisOf(product, isDated(...range)) !== priceBasis) setFilters(withoutPrice);
    setDates(range);
  }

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
        priceBasis: item.priceBasis,
        onPress: () =>
          router.push({
            pathname: '/profiles/[id]',
            params: { id: item.id, ...tripParams, ...(place ? { place: place.ref } : {}) },
          }),
      }))
    : yachts.items?.map((item): Card => ({
        id: item.id,
        photo: item.image?.medium,
        name: item.name,
        details: [
          item.category?.name,
          item.maxPersons && t('yacht.capacity.guests', { smart_count: item.maxPersons }),
          item.departures?.map(departure => departure.name).join(', '),
        ]
          .filter(Boolean)
          .join(' · '),
        offer: offerInEuros(item.offer),
        priceBasis: item.priceBasis,
        stay: item.stay && { nights: item.stay.nights, offer: offerInEuros(item.stay.offer) },
        onPress: () =>
          router.push({
            pathname: '/yachts/[id]',
            params: { id: item.id, ...tripParams, ...(item.departures?.length === 1 ? { departure: item.departures[0].ref } : {}) },
          }),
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
            onPress={() => chooseProduct(item.value)}
            style={[styles.productButton, product === item.value && styles.productChosen]}
          >
            <Text style={[styles.productLabel, product === item.value && styles.productLabelChosen]}>{item.label}</Text>
          </Pressable>
        ))}
      </View>
      <View style={styles.form}>
        <FieldButton
          label={t('public.search.filters.location')}
          value={place?.name}
          placeholder={t('home.search.where.placeholder')}
          onPress={() => setSheet('where')}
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
      {results.error ? (
        <>
          <Text style={styles.emptyText}>{t('app.request.failed')}</Text>
          <TextLink onPress={results.retry}>{t('app.retry')}</TextLink>
        </>
      ) : (
        <>
          <Text style={styles.emptyText}>
            {t(skipper ? 'public.search.no.result' : datedYacht ? 'public.search.yachts.unavailable' : 'public.search.yachts.none')}
          </Text>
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
          {datedYacht && (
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
      <PlaceSearchSheet
        visible={sheet === 'where'}
        title={t('public.search.filters.location')}
        product={product}
        anyLabel={t('places.anywhere')}
        selected={place}
        onClose={() => setSheet(null)}
        onChange={next => {
          setPlace(next);
          setSheet(null);
        }}
      />
      <DatesSheet
        visible={sheet === 'dates'}
        value={[from, to]}
        onClose={() => setSheet(null)}
        onApply={range => {
          chooseDates(range);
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
  nearby: { textAlign: 'center', fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink, marginTop: space(2) },
  dates: { textAlign: 'center', backgroundColor: colors.white, borderRadius: radius.control, padding: space(3) },
  browse: { textAlign: 'center', paddingVertical: space(3), textDecorationLine: 'underline' },
  emptyText: { textAlign: 'center', fontFamily: fonts.sans, fontSize: 17, lineHeight: 24, color: colors.muted },
});
