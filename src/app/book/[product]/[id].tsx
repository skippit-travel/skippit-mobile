import { useState } from 'react';
import { ActivityIndicator, KeyboardAvoidingView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams, usePreventRemove, type Href } from 'expo-router';
import { useHeaderHeight } from 'expo-router/react-navigation';
import { SafeAreaView } from 'react-native-safe-area-context';
import useSWR from 'swr';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import CancellationPolicy from '@/components/booking/cancellation-policy';
import ProductSummary from '@/components/booking/product-summary';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import TextField from '@/components/general/text-field';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import FactList from '@/components/product/fact-list';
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
import type * as Api from '@/utils/shapes/api-types';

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
  const [sending, setSending] = useState(false);
  const [failure, setFailure] = useState<'failed' | 'unconfirmed' | 'changed'>();
  const [changedFrom, setChangedFrom] = useState<{ total?: number; quote?: string; terms: boolean }>();
  const allowLeaving = usePreventRemove(sending);
  const headerHeight = useHeaderHeight();
  const offer = offerInEuros(overview?.offer);
  const texts = overview?.requireApproval === false ? 'BookInstant' : 'BookRequest';

  function failureMessage(kind: 'failed' | 'unconfirmed' | 'changed') {
    if (kind === 'failed') return t(`${texts}.failed`);
    if (kind === 'unconfirmed') return t('app.book.unconfirmed');
    if (!changedFrom || !offer || overview?.quote?.id === changedFrom.quote) return t('BookRequest.quoteChanged');
    if (changedFrom.total !== undefined && changedFrom.total !== offer.total) {
      return t('BookRequest.priceChanged', { before: formatCurrency(changedFrom.total), after: formatCurrency(offer.total) });
    }
    return t(changedFrom.terms ? 'BookRequest.termsChanged' : 'BookRequest.quoteChanged');
  }

  async function onRequest() {
    if (!overview?.offer || !from || !to) return;
    setSending(true);
    setFailure(undefined);
    try {
      const created = await api.post<CreatedBookingDef>(paths.bookings, {
        product: Number(id),
        from,
        to,
        guests: Number(guests),
        departure: overview.requestParams.departure?.ref,
        quote: overview.quote?.id,
        message: skipper ? message : undefined,
      });
      refreshTrips();
      refreshConversations();
      refreshAvailability(id);
      allowLeaving();
      const next = { bookingId: String(created.bookingId) };
      router.replace(created.skipPayment ? { pathname: '/book/success', params: next } : { pathname: '/payments/bank', params: next });
    } catch (error) {
      refreshTrips();
      refreshConversations();
      refreshAvailability(id);
      const reason =
        error instanceof ApiError && typeof error.data === 'object' && error.data && 'message' in error.data
          ? error.data.message
          : undefined;
      setChangedFrom({ total: offer?.total, quote: overview.quote?.id, terms: reason === 'quote.changed' });
      await mutate();
      setFailure(!(error instanceof ApiError) || error.status >= 500 ? 'unconfirmed' : error.status === 409 ? 'changed' : 'failed');
      setSending(false);
    }
  }

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;

  if (!isAuthenticated) {
    return <LogInPrompt title={t('BookRequest.title')} text={t('app.book.signed.out')} redirect={String(screenHref(params))} />;
  }

  const unavailable = !from || !to || !guests || (error instanceof ApiError && error.status === 404);

  return (
    <KeyboardAvoidingView style={styles.screen} behavior="padding" keyboardVerticalOffset={headerHeight}>
      <ScrollView contentContainerStyle={styles.scroll} keyboardShouldPersistTaps="handled">
        <Heading>{t(`${texts}.title`)}</Heading>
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
            <ProductSection title={t('BookRequest.details.title')}>
              <FactList
                facts={[
                  {
                    label: t('BookRequest.details.checkIn'),
                    value: formatStayDay(overview.requestParams.from, overview.quote?.checkInTime),
                  },
                  {
                    label: t('BookRequest.details.checkOut'),
                    value: formatStayDay(overview.requestParams.to, overview.quote?.checkOutTime),
                  },
                  {
                    label: t('BookRequest.details.departure'),
                    value: overview.requestParams.departure && placeLabel(overview.requestParams.departure),
                  },
                  { label: t('BookRequest.details.guests'), value: overview.requestParams.guests },
                ]}
              />
            </ProductSection>
            <ProductSection title={t('OverviewOffer.offer')}>
              <ProductSummary product={overview.product} query={{ from, to, guests, departure }} disabled={sending} />
              {offer && (
                <OfferBreakdown
                  from={overview.requestParams.from}
                  to={overview.requestParams.to}
                  offer={offer}
                  breakdown={overview.quote?.breakdown}
                />
              )}
            </ProductSection>
            {skipper && (
              <ProductSection>
                <TextField
                  label={t('BookRequest.message.title.skipper')}
                  hint={t('BookRequest.message.description')}
                  value={message}
                  onChangeText={setMessage}
                  placeholder={t('BookRequest.message.placeholder')}
                  autoCapitalize="sentences"
                  multiline
                />
              </ProductSection>
            )}
            {overview.cancellation && (
              <ProductSection title={t('BookRequest.cancellation.title')}>
                <CancellationPolicy cancellation={overview.cancellation} />
              </ProductSection>
            )}
            <View style={styles.explanation}>
              <Text style={styles.explanationTitle}>{t(`${texts}.explanation.title`)}</Text>
              <Text style={styles.explanationText}>{t(`${texts}.explanation.charge`)}</Text>
            </View>
          </>
        )}
      </ScrollView>
      <SafeAreaView edges={['bottom']} style={styles.bar}>
        <Alert tone="error" messages={failure ? [failureMessage(failure)] : []} />
        <Button
          label={t(`${texts}.submit`)}
          disabled={!overview?.offer || unavailable || (skipper && !overview.requestParams.departure) || !!meInfo?.isOwner || sending}
          onPress={onRequest}
        />
      </SafeAreaView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { flex: 1, backgroundColor: colors.white },
  scroll: { paddingHorizontal: space(5), paddingTop: space(2), paddingBottom: space(6), gap: space(2) },
  unavailable: { paddingVertical: space(4), fontFamily: fonts.sansBold, fontSize: 16, color: colors.danger },
  failedLoad: { gap: space(2), paddingVertical: space(4) },
  explanation: { gap: space(1), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  explanationTitle: { fontFamily: fonts.sansSemiBold, fontSize: 15, lineHeight: 22, color: colors.ink },
  explanationText: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.body },
  bar: { gap: space(3), paddingHorizontal: space(5), paddingVertical: space(3), borderTopWidth: 1, borderTopColor: colors.line },
});
