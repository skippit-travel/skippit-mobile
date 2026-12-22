import { useRef, useState } from 'react';
import { ActivityIndicator, KeyboardAvoidingView, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams, usePreventRemove } from 'expo-router';
import { useHeaderHeight } from 'expo-router/react-navigation';
import { Lock } from 'lucide-react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import useSWR, { SWRConfig } from 'swr';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import DropIn, { clearCard, requestNonce, type DropInHandle, type DropInMessage } from '@/components/payment/drop-in';
import { refreshTrip, refreshTrips } from '@/actions/refresh';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatCurrency, paysForTrip } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

type Failure = 'declined' | 'notPayable' | 'unconfirmed';
type PaymentParams = { bookingId: string };

const cachePerVisit = { provider: () => new Map() };

function failureOf(error: unknown): Failure {
  if (!(error instanceof ApiError)) return 'unconfirmed';
  if (error.status === 402) return 'declined';
  if (error.status === 404 || error.status === 409) return 'notPayable';
  return 'unconfirmed';
}

export default function PaymentScreen() {
  const { t } = useI18n();
  const { bookingId } = useLocalSearchParams<PaymentParams>();
  const { initialized, isAuthenticated } = useAuthenticated();

  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) {
    return <LogInPrompt text={t('app.payment.signed.out')} redirect={`/payments/bank?bookingId=${bookingId}`} />;
  }
  return (
    <SWRConfig value={cachePerVisit}>
      <PaymentForm key={bookingId} bookingId={bookingId} />
    </SWRConfig>
  );
}

function PaymentForm({ bookingId }: PaymentParams) {
  const { t } = useI18n();
  const { data: booking } = useSWR<BookingDef, Error>(paths.booking(bookingId));
  const webView = useRef<DropInHandle>(null);
  const {
    data: clientToken,
    error: tokenError,
    mutate: retryToken,
  } = useSWR<string, Error>(paths.braintreeClientToken, { revalidateOnReconnect: false });
  const [ready, setReady] = useState(false);
  const [startFailed, setStartFailed] = useState(false);
  const [payStep, setPayStep] = useState<'nonce' | 'checkout'>();
  const [failure, setFailure] = useState<Failure>();
  const unavailable = !!tokenError || startFailed;
  const allowLeaving = usePreventRemove(!!payStep);
  const headerHeight = useHeaderHeight();

  function onRetry() {
    setStartFailed(false);
    setReady(false);
    retryToken(undefined);
  }

  function onPay() {
    setPayStep('nonce');
    setFailure(undefined);
    webView.current?.injectJavaScript(requestNonce);
  }

  async function onMessage(message: DropInMessage) {
    if (message.type === 'ready') return setReady(true);
    if (message.type === 'failed') {
      setStartFailed(true);
      setReady(false);
      return setPayStep(step => (step === 'checkout' ? step : undefined));
    }
    if (message.type === 'invalid') return setPayStep(undefined);
    setPayStep('checkout');
    try {
      await api.post(paths.braintreeCheckout, undefined, { bookingId, nonce: message.nonce });
      await (booking ? refreshTrip(booking) : refreshTrips());
      allowLeaving();
      router.replace({ pathname: '/book/success', params: { bookingId } });
    } catch (error) {
      refreshTrips();
      setFailure(failureOf(error));
      webView.current?.injectJavaScript(clearCard);
      setPayStep(undefined);
    }
  }

  return (
    <KeyboardAvoidingView style={styles.screen} behavior="padding" keyboardVerticalOffset={headerHeight}>
      <View style={styles.header}>
        <Heading>{t('BankPage.title')}</Heading>
        {booking && (
          <View style={styles.amount}>
            <View style={styles.row}>
              <Text style={styles.label}>{t(paysForTrip(booking) ? 'BookTrip.total' : 'BookSuccess.amount')}</Text>
              <Text style={styles.value}>{formatCurrency((booking.paymentTotal ?? booking.offer.total) / 100)}</Text>
            </View>
            {paysForTrip(booking) && (
              <Text style={styles.label}>{t(booking.paymentDueAt ? 'BankPage.trip.charged' : 'BankPage.trip.held')}</Text>
            )}
          </View>
        )}
        <Alert tone="error" messages={failure ? [t(`BankPage.${failure}`)] : []} />
        {failure === 'notPayable' && (
          <TextLink onPress={() => router.replace({ pathname: '/trips/[id]', params: { id: bookingId } })}>
            {t('BookSuccess.view')}
          </TextLink>
        )}
      </View>
      {unavailable && (
        <View style={styles.unavailable}>
          <Paragraph>{t('BankPage.unavailable')}</Paragraph>
          <TextLink onPress={onRetry}>{t('app.retry')}</TextLink>
        </View>
      )}
      {!unavailable && (
        <View style={styles.form}>
          {clientToken && <DropIn ref={webView} clientToken={clientToken} onMessage={onMessage} />}
          {!ready && <ActivityIndicator color={colors.primary} style={styles.loading} />}
        </View>
      )}
      {!unavailable && (
        <SafeAreaView edges={['bottom']} style={styles.bar}>
          <Button label={t('BankPage.pay')} disabled={!ready || !!payStep} onPress={onPay} />
          <View style={styles.secure}>
            <Lock size={14} color={colors.muted} />
            <Text style={styles.secureText}>{t('BankPage.secure')}</Text>
          </View>
        </SafeAreaView>
      )}
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.white },
  header: { gap: space(3), paddingHorizontal: space(5), paddingTop: space(2), paddingBottom: space(3) },
  amount: { gap: space(1), padding: space(3), borderRadius: radius.panel, backgroundColor: colors.tint },
  row: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4) },
  label: { fontFamily: fonts.sans, fontSize: 14, lineHeight: 20, color: colors.body },
  value: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
  unavailable: { gap: space(2), paddingHorizontal: space(5) },
  form: { flex: 1, paddingHorizontal: space(3) },
  loading: { ...StyleSheet.absoluteFill },
  bar: { gap: space(2), paddingHorizontal: space(5), paddingVertical: space(3), borderTopWidth: 1, borderTopColor: colors.line },
  secure: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: space(1.5) },
  secureText: { fontFamily: fonts.sans, fontSize: 13, color: colors.muted },
});
