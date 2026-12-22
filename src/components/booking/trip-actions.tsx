import { StyleSheet, View } from 'react-native';
import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshTrip } from '@/actions/refresh';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import { Paragraph } from '@/components/general/typography';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';
import { formatCurrency, paysForTrip } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

const TripActions = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const id = String(booking.id);
  const allows = (action: 'PAY' | 'CANCEL') => !!booking.actions?.includes(action);
  if (!allows('PAY') && !allows('CANCEL') && !error) return null;

  function cancelMessage() {
    if (booking.companion?.endsWithThisBooking) return t('CancelBooking.confirm.trip');
    if (booking.cancellationRefund === undefined) return t('CancelBooking.confirm');
    if (booking.cancellationRefund === 0) return t('CancelBooking.confirm.noRefund');
    return t('CancelBooking.confirm.refund', {
      refund: formatCurrency(booking.cancellationRefund / 100),
      total: formatCurrency(booking.offer.total / 100),
    });
  }

  return (
    <View style={styles.block}>
      {allows('PAY') && paysForTrip(booking) && (
        <Paragraph>{t('PaymentDue.total', { total: formatCurrency((booking.paymentTotal ?? 0) / 100) })}</Paragraph>
      )}
      {allows('PAY') && (
        <Button
          label={t('BankPage.pay')}
          disabled={saving}
          onPress={() => router.push({ pathname: '/payments/bank', params: { bookingId: id } })}
        />
      )}
      {allows('CANCEL') && (
        <Button
          variant="danger"
          label={t('CancelBooking.cancel')}
          disabled={saving}
          onPress={() =>
            confirm(cancelMessage(), t('CancelBooking.cancel'), () =>
              save(() => api.put(paths.bookingCancel(id)).finally(() => refreshTrip(booking)), 'CancelBooking.failed')
            )
          }
        />
      )}
      <Alert tone="error" messages={error ? [t(error)] : []} />
    </View>
  );
};

export default TripActions;

const styles = StyleSheet.create({
  block: { gap: space(3) },
});
