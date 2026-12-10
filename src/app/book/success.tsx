import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import { CircleCheck } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import Button from '@/components/general/button';
import { Heading, Paragraph, TextLink } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatCurrency } from '@/utils/money';
import type BookingDef from '@/utils/shapes/booking-def';

export default function BookSuccessScreen() {
  const { t } = useI18n();
  const { bookingId } = useLocalSearchParams<{ bookingId: string }>();
  const { data: booking, error, mutate } = useSWR<BookingDef, Error>(paths.booking(bookingId));

  function onView() {
    router.dismissAll();
    router.navigate('/trips');
    router.push({ pathname: '/trips/[id]', params: { id: bookingId } });
  }

  if (!booking && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!booking) {
    return (
      <View style={styles.screen}>
        <Paragraph>{t('app.request.failed')}</Paragraph>
        <TextLink onPress={() => mutate()}>{t('app.retry')}</TextLink>
      </View>
    );
  }

  return (
    <View style={styles.screen}>
      <CircleCheck size={48} color={colors.primary} />
      <Heading>{t('BookSuccess.title')}</Heading>
      <Paragraph>{t('BookSuccess.description')}</Paragraph>
      <View style={styles.summary}>
        <View style={styles.row}>
          <Text style={styles.label}>{t('BookSuccess.booking')}</Text>
          <Text style={styles.value}>{`#${booking.id}`}</Text>
        </View>
        <View style={styles.row}>
          <Text style={styles.label}>{t('BookSuccess.amount')}</Text>
          <Text style={styles.value}>{formatCurrency(booking.offer.total / 100)}</Text>
        </View>
      </View>
      <Button label={t('BookSuccess.view')} onPress={onView} />
    </View>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  screen: { flex: 1, gap: space(4), padding: space(5), backgroundColor: colors.white },
  summary: { gap: space(2), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  row: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4) },
  label: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  value: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
});
