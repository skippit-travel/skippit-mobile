import { StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { paths } from '@/actions/paths';
import BookingScreen from '@/components/booking/booking-screen';
import BookingActions from '@/components/business/booking-actions';
import Avatar from '@/components/general/avatar';
import { Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

export default function BusinessBookingScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  return (
    <BookingScreen
      id={id}
      path={paths.businessBooking(id)}
      notFound={<Paragraph style={styles.message}>{t('app.booking.not.found')}</Paragraph>}
    >
      {booking => (
        <>
          <View style={styles.client}>
            <Avatar name={booking.user?.name} photo={booking.user?.photo} size={56} />
            <View style={styles.main}>
              <Text style={styles.name}>{booking.user?.name}</Text>
              <Text style={styles.role}>{t('BookingDetailsContent.client')}</Text>
            </View>
          </View>
          <BookingActions booking={booking} />
        </>
      )}
    </BookingScreen>
  );
}

const styles = StyleSheet.create({
  message: { padding: space(5) },
  client: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  main: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  role: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
