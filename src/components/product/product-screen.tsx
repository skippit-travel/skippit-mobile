import { useState, type ReactNode } from 'react';
import { ActivityIndicator, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { SafeAreaView } from 'react-native-safe-area-context';
import { ApiError } from '@/actions/api';
import Button from '@/components/general/button';
import DatesSheet from '@/components/general/dates-sheet';
import FieldButton from '@/components/general/field-button';
import GuestsField from '@/components/general/guests-field';
import { TextLink } from '@/components/general/typography';
import OfferBreakdown from '@/components/product/offer-breakdown';
import ProductSection from '@/components/product/product-section';
import PlaceSheet from '@/components/search/place-sheet';
import useCheckAvailability from '@/hooks/use-check-availability';
import { useDepartures } from '@/hooks/use-place-search';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatDate, formatShortDate } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import { placeLabel, placeOption } from '@/utils/place';
import type { Product } from '@/utils/search';
import type { DateRange } from '@/components/general/date-range-calendar';
import type OfferDef from '@/utils/shapes/offer-def';
import type PlaceDef from '@/utils/shapes/place-def';

export type TripParams = { id: string; from?: string; to?: string; guests?: string; departure?: string; place?: string };

export type Availability = {
  isDayDisabled: (day: string) => boolean;
  onDraftChange?: (range: DateRange) => void;
  offer: OfferDef | null | undefined;
  checking: boolean;
  checkFailed: boolean;
  retryCheck: () => void;
};

type Props = TripParams & {
  product: Product;
  header?: ReactNode;
  children: ReactNode;
  availability?: Availability;
  points?: PlaceDef[];
  point?: PlaceDef;
};

const shortDay = (day: string) => formatDate(day, { day: 'numeric', month: 'short' }, 'en-GB');

export const ProductLoading = ({ error, onRetry }: { error?: Error; onRetry: () => void }) => {
  const { t } = useI18n();
  if (!error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (error instanceof ApiError && error.status === 404) return <Text style={styles.message}>{t('app.product.not.found')}</Text>;
  return (
    <View style={styles.failed}>
      <Text style={styles.failedText}>{t('app.request.failed')}</Text>
      <TextLink onPress={onRetry}>{t('app.retry')}</TextLink>
    </View>
  );
};

const ProductScreen = ({
  product,
  id,
  from,
  to,
  guests,
  departure: wanted,
  place,
  header,
  children,
  availability,
  points = [],
  point,
}: Props) => {
  const { t } = useI18n();
  const skipper = product === 'SKIPPER';
  const { departures, isLoading: loadingDepartures, reload: reloadDepartures } = useDepartures(skipper ? id : null, place);
  const crewAvailability: Availability = useCheckAvailability(skipper ? id : null, from, to);
  const { isDayDisabled, onDraftChange, offer, checking, checkFailed, retryCheck } = availability ?? crewAvailability;
  const [sheet, setSheet] = useState<'dates' | 'departure' | null>(null);
  const guestCount = Number(guests) || 1;
  const chosen = skipper ? (departures.find(item => item.ref === wanted) ?? (departures.length === 1 ? departures[0] : undefined)) : point;
  const departure = chosen?.ref;
  const needsDates = offer === undefined && !checking && !checkFailed;
  const choosesDeparture = skipper || points.length > 1;

  function openDates() {
    onDraftChange?.([from ?? null, to ?? null]);
    setSheet('dates');
  }

  function openDeparture() {
    reloadDepartures();
    setSheet('departure');
  }

  function onBook() {
    if (!offer || !from || !to) return;
    if (skipper && !departure) return openDeparture();
    router.push({
      pathname: '/book/[product]/[id]',
      params: { product: skipper ? 'skippers' : 'yachts', id, from, to, guests: String(guestCount), ...(departure ? { departure } : {}) },
    });
  }

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.scroll}>
        <View style={styles.body}>
          {header && <View style={styles.cover}>{header}</View>}
          {children}
          <ProductSection
            title={offer ? t('BusinessProfileCheckAvailability.price.title') : t('BusinessProfileCheckAvailability.add-dates')}
          >
            <View style={styles.form}>
              <View style={[styles.row, styles.divided]}>
                <FieldButton
                  label={t('BusinessProfileCheckAvailability.check-in')}
                  value={from && formatShortDate(from)}
                  placeholder={t('public.search.filters.add-date')}
                  onPress={openDates}
                  style={styles.dividedRight}
                />
                <FieldButton
                  label={t('BusinessProfileCheckAvailability.check-out')}
                  value={to && formatShortDate(to)}
                  placeholder={t('public.search.filters.add-date')}
                  onPress={openDates}
                />
              </View>
              {choosesDeparture && (
                <FieldButton
                  label={t('BusinessProfileCheckAvailability.departure')}
                  value={chosen && placeLabel(chosen)}
                  placeholder={t('BusinessProfileCheckAvailability.departure.placeholder')}
                  onPress={openDeparture}
                  style={styles.divided}
                />
              )}
              <GuestsField value={guestCount} onChange={value => router.setParams({ guests: String(value) })} />
            </View>
            {offer === null && <Text style={styles.unavailable}>{t('BusinessProfileCheckAvailability.not-available')}</Text>}
            {checkFailed && <Text style={styles.unavailable}>{t('app.request.failed')}</Text>}
            {offer && from && to && <OfferBreakdown from={from} to={to} offer={offer} />}
            <Text style={styles.note}>{t('BusinessProfileCheckAvailability.no-charge')}</Text>
          </ProductSection>
        </View>
      </ScrollView>
      <SafeAreaView edges={['bottom']} style={styles.bar}>
        <View style={styles.barPrice}>
          {checking && <ActivityIndicator color={colors.primary} />}
          {checkFailed && <TextLink onPress={retryCheck}>{t('app.retry')}</TextLink>}
          {needsDates && <Text style={styles.dates}>{t('BusinessProfileCheckAvailability.add-dates')}</Text>}
          {offer === null && <Text style={styles.unavailable}>{t('BusinessProfileCheckAvailabilityMobile.not-available')}</Text>}
          {offer && (
            <>
              <Text style={styles.total}>{formatCurrency(offer.total)}</Text>
              {from && to && <TextLink style={styles.dates} onPress={openDates}>{`${shortDay(from)} – ${shortDay(to)}`}</TextLink>}
            </>
          )}
        </View>
        {needsDates ? (
          <Button label={t('BusinessProfileCheckAvailabilityMobile.add-dates')} onPress={openDates} />
        ) : (
          <Button label={t('BusinessProfileCheckAvailabilityMobile.request')} disabled={!offer} onPress={onBook} />
        )}
      </SafeAreaView>
      <DatesSheet
        visible={sheet === 'dates'}
        value={[from ?? null, to ?? null]}
        isDayDisabled={isDayDisabled}
        onDraftChange={onDraftChange}
        onClose={() => {
          onDraftChange?.([from ?? null, to ?? null]);
          setSheet(null);
        }}
        onApply={([nextFrom, nextTo]) => {
          router.setParams({ from: nextFrom ?? undefined, to: nextTo ?? undefined, ...(departure ? { departure } : {}) });
          setSheet(null);
        }}
      />
      {choosesDeparture && (
        <PlaceSheet
          visible={sheet === 'departure'}
          title={t('BusinessProfileCheckAvailability.departure')}
          options={(skipper ? departures : points).map(placeOption)}
          loading={skipper && loadingDepartures}
          selected={departure}
          onClose={() => setSheet(null)}
          onChange={value => {
            if (skipper) router.setParams({ departure: value ?? undefined });
            else if (value && value !== departure) router.setParams({ departure: value, from: undefined, to: undefined });
            setSheet(null);
          }}
        />
      )}
    </View>
  );
};

export default ProductScreen;

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { padding: space(5), fontFamily: fonts.sans, fontSize: 17, lineHeight: 24, color: colors.muted },
  failed: { gap: space(2), padding: space(5) },
  failedText: { fontFamily: fonts.sans, fontSize: 17, lineHeight: 24, color: colors.muted },
  screen: { flex: 1, backgroundColor: colors.white },
  scroll: { paddingBottom: space(6) },
  body: { paddingHorizontal: space(5), paddingTop: space(5) },
  cover: { marginBottom: space(5) },
  form: { overflow: 'hidden', borderWidth: 1, borderColor: colors.line, borderRadius: radius.control },
  row: { flexDirection: 'row' },
  divided: { borderBottomWidth: 1, borderBottomColor: colors.line },
  dividedRight: { borderRightWidth: 1, borderRightColor: colors.line },
  unavailable: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.danger },
  note: { textAlign: 'center', fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  bar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: space(4),
    paddingHorizontal: space(5),
    paddingTop: space(3),
    paddingBottom: space(3),
    borderTopWidth: 1,
    borderTopColor: colors.line,
    backgroundColor: colors.white,
  },
  barPrice: { flex: 1 },
  total: { fontFamily: fonts.display, fontSize: 20, color: colors.ink },
  dates: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
