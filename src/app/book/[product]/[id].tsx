import { StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { Heading, Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatShortDate } from '@/utils/date';

export default function BookScreen() {
  const { t } = useI18n();
  const { from, to, guests } = useLocalSearchParams<{ product: string; id: string; from?: string; to?: string; guests?: string }>();
  return (
    <View style={styles.screen}>
      <Heading>{t('BusinessProfileCheckAvailability.request')}</Heading>
      <View style={styles.trip}>
        {from && to && <Text style={styles.tripText}>{`${formatShortDate(from)} – ${formatShortDate(to)}`}</Text>}
        <Text style={styles.tripText}>{t('yacht.capacity.guests', { smart_count: Number(guests) || 1 })}</Text>
      </View>
      <Paragraph>{t('app.placeholder.text')}</Paragraph>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, gap: space(4), padding: space(5), backgroundColor: colors.white },
  trip: { gap: space(1), padding: space(4), borderRadius: radius.panel, backgroundColor: colors.tint },
  tripText: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
});
