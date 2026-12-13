import { StyleSheet, View } from 'react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshBooking } from '@/actions/refresh';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';
import type BookingDef from '@/utils/shapes/booking-def';
import type * as Api from '@/utils/shapes/api-types';

const requests = { approve: paths.bookingApprove, reject: paths.bookingReject, cancel: paths.bookingCancel };

const BookingActions = ({ booking }: { booking: BookingDef }) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const id = String(booking.id);
  const refresh = () => Promise.all([refreshBooking(id), booking.companion && refreshBooking(String(booking.companion.id))]);

  const button = (action: keyof typeof requests, variant: 'primary' | 'outline' | 'danger') => (
    <View style={styles.button}>
      <Button
        variant={variant}
        label={t(`BusinessBookingActions.${action}`)}
        disabled={saving}
        onPress={() =>
          confirm(t(`BusinessBookingActions.${action}.confirm`), t(`BusinessBookingActions.${action}`), () =>
            save(() => api.put(requests[action](id)).finally(refresh), `BusinessBookingActions.${action}.failed`)
          )
        }
      />
    </View>
  );

  const allows = (action: Api.BookingAction) => !!booking.actions?.includes(action);
  const decides = allows('APPROVE') || allows('REJECT');
  const cancels = allows('CANCEL') && !allows('REJECT');
  if (!decides && !cancels && !error) return null;
  return (
    <View style={styles.block}>
      {decides && (
        <View style={styles.row}>
          {allows('APPROVE') && button('approve', 'primary')}
          {allows('REJECT') && button('reject', 'outline')}
        </View>
      )}
      {cancels && <View style={styles.row}>{button('cancel', 'danger')}</View>}
      <Alert tone="error" messages={error ? [t(error)] : []} />
    </View>
  );
};

export default BookingActions;

const styles = StyleSheet.create({
  block: { gap: space(3) },
  row: { flexDirection: 'row', gap: space(3) },
  button: { flex: 1 },
});
