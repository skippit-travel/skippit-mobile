import { useState } from 'react';
import { ActivityIndicator, KeyboardAvoidingView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router, Stack, useLocalSearchParams, usePreventRemove, type Href } from 'expo-router';
import { useHeaderHeight } from 'expo-router/react-navigation';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Anchor, CalendarDays, Users } from 'lucide-react-native';
import useSWR from 'swr';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import CancellationPolicy from '@/components/booking/cancellation-policy';
import SkipperPicker, { useEligibleSkippers } from '@/components/booking/skipper-picker';
import ProductSummary from '@/components/booking/product-summary';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import { Paragraph, TextLink } from '@/components/general/typography';
import OfferBreakdown from '@/components/product/offer-breakdown';
import ProductSection from '@/components/product/product-section';
import { refreshAvailability } from '@/hooks/use-check-availability';
import { refreshConversations, refreshTrips } from '@/actions/refresh';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatStayDay } from '@/utils/date';
import { formatCurrency, offerInEuros } from '@/utils/money';
import { placeLabel } from '@/utils/place';
import type { BookingOverviewDef, CreatedBookingDef } from '@/utils/shapes/booking-def';
import type { SkipperTeaserDef } from '@/utils/shapes/skipper-def';
import type * as Api from '@/utils/shapes/api-types';

const isRefused = (error: Error) => error instanceof ApiError && [400, 404, 409].includes(error.status);

type Params = { product: string; id: string; from?: string; to?: string; guests?: string; departure?: string };

function screenHref({ product, id, ...query }: Params) {
  const search = Object.entries(query)
    .filter(([, value]) => value)
    .map(([key, value]) => `${key}=${encodeURIComponent(value ?? '')}`)
    .join('&');
  return `/book/${product}/${id}?${search}` as Href;
}

export default function BookScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<Params>();
  const { product, id, from, to, guests, departure } = params;
  const skipper = product === 'skippers';
  const { initialized, isAuthenticated } = useAuthenticated();
  const {
    data: overview,
    error,
    mutate,
  } = useSWR<BookingOverviewDef, Error>(
    isAuthenticated && from && to && guests ? [paths.bookingsOverview, { product: id, from, to, guests, departure }] : null
  );
  const { data: meInfo } = useSWR<Api.UserInfoDto>(isAuthenticated && skipper ? paths.productCrewMeInfo(id) : null);
  const [message, setMessage] = useState('');
  const [crew, setCrew] = useState<SkipperTeaserDef>();
  const crewOptions = useEligibleSkippers(
    !skipper && overview?.offer ? id : undefined,
    overview?.requestParams.departure,
    from,
    to,
    guests
  );
  const departureRef = overview?.requestParams.departure?.ref;
  const tripOverview = useSWR<BookingOverviewDef, Error>(
    crew && departureRef ? [paths.bookingsOverview, { product: id, from, to, guests, departure: departureRef, skipper: crew.id }] : null,
    {
      shouldRetryOnError: error => !isRefused(error),
      onError: error => {
        if (!isRefused(error)) return;
        setCrew(undefined);
        crewOptions.retry();
      },
    }
  );
  const quoted = crew ? tripOverview.data : overview;
  const [sending, setSending] = useState(false);
  const [failure, setFailure] = useState<'failed' | 'unconfirmed' | 'changed'>();
  const allowLeaving = usePreventRemove(sending);
  const headerHeight = useHeaderHeight();
  const offer = offerInEuros(quoted?.offer);
  const crewOffer = crew ? offerInEuros(quoted?.skipperOffer) : undefined;
  const quotedTotal = offer && (!crew || crewOffer) ? offer.total + (crewOffer?.total ?? 0) : undefined;
  const quoteKey = String(crew?.id);
  const [consents, setConsents] = useState<Record<string, { total?: number; quote?: string; terms: boolean }>>({});
  const consented = consents[quoteKey];
  if (quoted?.quote && !consented) {
    setConsents({ ...consents, [quoteKey]: { total: quotedTotal, quote: quoted.quote.id, terms: false } });
  }
  const texts = overview?.requireApproval === false && !crew ? 'BookInstant' : 'BookRequest';
  const explanation = crew ? 'BookTrip' : texts;
  const messageTitle = crew
    ? 'BookRequest.message.title.trip'
    : skipper
      ? 'BookRequest.message.title.skipper'
      : 'BookRequest.message.title.yacht';

  async function send(departureRef?: string, quote?: string) {
    const request = { from, to, guests: Number(guests), departure: departureRef, quote, message };
    if (!crew) {
      const created = await api.post<CreatedBookingDef>(paths.bookings, { ...request, product: Number(id) });
      const next = { bookingId: String(created.bookingId) };
      return created.skipPayment
        ? { pathname: '/book/success' as const, params: next }
        : { pathname: '/payments/bank' as const, params: next };
    }
    const created = await api.post<Api.CreatedTripResponse>(paths.bookingsTrips, { ...request, yacht: Number(id), skipper: crew.id });
    const yachtBooking = String(created.yachtBookingId);
    return created.skipPayment
      ? { pathname: '/book/success' as const, params: { bookingId: yachtBooking } }
      : { pathname: '/payments/bank' as const, params: { bookingId: yachtBooking, skipperBookingId: String(created.skipperBookingId) } };
  }

  function changeNotice() {
    if (!consented || quotedTotal === undefined || quoted?.quote?.id === consented.quote) return undefined;
    if (consented.total !== undefined && consented.total !== quotedTotal) {
      return t('BookRequest.priceChanged', { before: formatCurrency(consented.total), after: formatCurrency(quotedTotal) });
    }
    return consented.terms ? t('BookRequest.termsChanged') : undefined;
  }

  function failureMessage(kind: 'failed' | 'unconfirmed' | 'changed') {
    if (kind === 'failed') return t(`${texts}.failed`);
    if (kind === 'unconfirmed') return t('app.book.unconfirmed');
    return changeNotice() ?? t('BookRequest.quoteChanged');
  }

  const notice = failure ? failureMessage(failure) : changeNotice();

  function refreshDates() {
    refreshAvailability(id);
    if (crew) refreshAvailability(String(crew.id));
  }

  async function onRequest() {
    if (!quoted?.offer || !from || !to) return;
    setSending(true);
    setFailure(undefined);
    setConsents({ ...consents, [quoteKey]: { total: quotedTotal, quote: quoted.quote?.id, terms: false } });
    try {
      const next = await send(departureRef, quoted.quote?.id);
      refreshTrips();
      refreshConversations();
      refreshDates();
      allowLeaving();
      router.replace(next);
    } catch (error) {
      refreshTrips();
      refreshConversations();
      refreshDates();
      const reason =
        error instanceof ApiError && typeof error.data === 'object' && error.data && 'message' in error.data
          ? error.data.message
          : undefined;
      setConsents(all => (all[quoteKey] ? { ...all, [quoteKey]: { ...all[quoteKey], terms: reason === 'quote.changed' } } : all));
      if (crew && error instanceof ApiError && error.status < 500) crewOptions.retry();
      setSending(false);
      await (crew ? tripOverview.mutate() : mutate());
      setFailure(!(error instanceof ApiError) || error.status >= 500 ? 'unconfirmed' : error.status === 409 ? 'changed' : 'failed');
    }
  }

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;

  if (!isAuthenticated) {
    return <LogInPrompt title={t('BookRequest.title')} text={t('app.book.signed.out')} redirect={String(screenHref(params))} />;
  }

  const unavailable = !from || !to || !guests || (error instanceof ApiError && error.status === 404);

  return (
    <KeyboardAvoidingView style={styles.screen} behavior="padding" keyboardVerticalOffset={headerHeight}>
      <Stack.Screen options={{ title: t(`${texts}.title`), headerTitleStyle: styles.heading }} />
      <ScrollView contentContainerStyle={styles.scroll} keyboardShouldPersistTaps="handled">
        {unavailable && <Text style={styles.unavailable}>{t('BusinessProfileCheckAvailability.not-available')}</Text>}
        {!unavailable && error && (
          <View style={styles.failedLoad}>
            <Paragraph>{t('app.request.failed')}</Paragraph>
            <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
          </View>
        )}
        {!overview && !error && !unavailable && <ActivityIndicator color={colors.primary} />}
        {overview && !unavailable && (
          <>
            <View style={styles.itinerary}>
              <Text style={styles.kicker}>{t('BookRequest.details.title')}</Text>
              <ProductSummary product={overview.product} query={{ from, to, guests, departure }} disabled={sending} />
              <View style={[styles.row, styles.dates]}>
                <CalendarDays size={18} color={colors.marine} />
                <View style={styles.cell}>
                  <Text style={styles.caption}>{t('BookRequest.details.checkIn')}</Text>
                  <Text style={styles.day}>{formatStayDay(overview.requestParams.from, overview.quote?.checkInTime)}</Text>
                </View>
                <View style={styles.cell}>
                  <Text style={styles.caption}>{t('BookRequest.details.checkOut')}</Text>
                  <Text style={styles.day}>{formatStayDay(overview.requestParams.to, overview.quote?.checkOutTime)}</Text>
                </View>
              </View>
              <View style={styles.row}>
                {overview.requestParams.departure && (
                  <>
                    <Anchor size={18} color={colors.marine} />
                    <View style={styles.cell}>
                      <Text style={styles.caption}>{t('BookRequest.details.departure')}</Text>
                      <Text style={styles.value}>{placeLabel(overview.requestParams.departure)}</Text>
                    </View>
                  </>
                )}
                <Users size={18} color={colors.marine} />
                <Text style={styles.value}>{overview.requestParams.guests}</Text>
                <Text style={styles.caption}>{t('BookRequest.details.guests')}</Text>
              </View>
            </View>
            {!skipper && overview.offer && overview.requestParams.departure && from && to && guests && (
              <SkipperPicker
                from={from}
                to={to}
                guests={guests}
                departure={overview.requestParams.departure}
                skippers={crewOptions}
                selected={crew && quoted?.skipperOffer ? { ...crew, offer: quoted.skipperOffer } : crew}
                disabled={sending}
                onSelect={setCrew}
              />
            )}
            <View style={styles.explanation}>
              <Text style={styles.explanationTitle}>{t(`${explanation}.explanation.title`)}</Text>
              <Text style={styles.explanationText}>{t(`${explanation}.explanation.charge`)}</Text>
            </View>
            {offer && (
              <ProductSection title={t('OverviewOffer.offer')}>
                {crew && <Text style={styles.crewName}>{overview.product.name}</Text>}
                <OfferBreakdown
                  from={overview.requestParams.from}
                  to={overview.requestParams.to}
                  offer={offer}
                  breakdown={quoted?.quote?.breakdown}
                />
                {crew && crewOffer && quotedTotal !== undefined && (
                  <>
                    <Text style={styles.crewName}>{crew.name}</Text>
                    <OfferBreakdown from={overview.requestParams.from} to={overview.requestParams.to} offer={crewOffer} />
                    <View style={styles.total}>
                      <Text style={styles.totalText}>{t('BookTrip.total')}</Text>
                      <Text style={styles.totalText}>{formatCurrency(quotedTotal)}</Text>
                    </View>
                  </>
                )}
              </ProductSection>
            )}
            <ProductSection>
              <TextField
                label={t(messageTitle)}
                hint={t('BookRequest.message.description')}
                value={message}
                onChangeText={setMessage}
                placeholder={t('BookRequest.message.placeholder')}
                autoCapitalize="sentences"
                multiline
              />
            </ProductSection>
            {overview.cancellation && (
              <ProductSection title={t('BookRequest.cancellation.title')}>
                <CancellationPolicy cancellation={overview.cancellation} />
              </ProductSection>
            )}
          </>
        )}
      </ScrollView>
      <SafeAreaView edges={['bottom']} style={styles.bar}>
        {crew && !crewOffer && tripOverview.error && (
          <View style={styles.quoteError}>
            <Paragraph>{t('app.request.failed')}</Paragraph>
            <TextLink onPress={() => tripOverview.mutate()}>{t('app.retry')}</TextLink>
          </View>
        )}
        {crew && !crewOffer && !tripOverview.error && <ActivityIndicator color={colors.primary} />}
        <Alert tone="error" messages={notice ? [notice] : []} />
        <View style={styles.actions}>
          {quotedTotal !== undefined && (
            <View accessibilityLiveRegion="polite">
              <Text style={styles.price}>{formatCurrency(quotedTotal)}</Text>
              <Text style={styles.caption}>{t('BookTrip.total')}</Text>
            </View>
          )}
          <View style={styles.submit}>
            <Button
              label={t(`${texts}.submit`)}
              disabled={
                !quoted?.offer ||
                unavailable ||
                (skipper && !overview?.requestParams.departure) ||
                (!!crew && !crewOffer) ||
                !!meInfo?.isOwner ||
                sending
              }
              onPress={onRequest}
            />
          </View>
        </View>
      </SafeAreaView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { flex: 1, backgroundColor: colors.white },
  scroll: { paddingHorizontal: space(5), paddingTop: space(2), paddingBottom: space(6), gap: space(2) },
  heading: { fontFamily: fonts.display, fontSize: 22, color: colors.ink },
  kicker: { fontFamily: fonts.sansBold, fontSize: 15, letterSpacing: 0.4, color: colors.marine },
  itinerary: { gap: space(3), paddingVertical: space(2) },
  row: { flexDirection: 'row', gap: space(2), alignItems: 'center' },
  dates: { alignItems: 'flex-start' },
  cell: { flex: 1 },
  caption: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  day: { fontFamily: fonts.sansBold, fontSize: 14, color: colors.ink },
  value: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
  actions: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', gap: space(3) },
  submit: { flexGrow: 1, flexBasis: 172 },
  price: { fontFamily: fonts.display, fontSize: 19, letterSpacing: -0.4, color: colors.ink },
  unavailable: { paddingVertical: space(4), fontFamily: fonts.sansBold, fontSize: 16, color: colors.danger },
  quoteError: { gap: space(1) },
  failedLoad: { gap: space(2), paddingVertical: space(4) },
  explanation: { gap: space(1), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.mist },
  explanationTitle: { fontFamily: fonts.sansBold, fontSize: 15, lineHeight: 22, color: colors.ink },
  explanationText: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.body },
  crewName: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
  total: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: space(4),
    padding: space(4),
    borderRadius: radius.panel,
    backgroundColor: colors.mist,
  },
  totalText: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  bar: { gap: space(3), paddingHorizontal: space(5), paddingVertical: space(3), borderTopWidth: 1, borderTopColor: colors.line },
});
