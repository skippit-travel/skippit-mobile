import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { nightsBetween } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type OfferDef from '@/utils/shapes/offer-def';

type Props = { from: string; to: string; offer: OfferDef };

const OfferBreakdown = ({ from, to, offer }: Props) => {
  const { t } = useI18n();
  const rows = [
    { label: t('OverviewOffer.days', { smart_count: nightsBetween(from, to) }), amount: offer.amount },
    { label: t('OverviewOffer.skippit.fees'), amount: offer.commission },
    { label: t('OverviewOffer.vat'), amount: offer.vat },
  ];
  return (
    <View>
      {rows.map(row => (
        <View key={row.label} style={styles.row}>
          <Text style={styles.text}>{row.label}</Text>
          <Text style={styles.text}>{formatCurrency(row.amount)}</Text>
        </View>
      ))}
      <View style={[styles.row, styles.total]}>
        <Text style={[styles.text, styles.totalText]}>{t('OverviewOffer.total')}</Text>
        <Text style={[styles.text, styles.totalText]}>{formatCurrency(offer.total)}</Text>
      </View>
    </View>
  );
};

export default OfferBreakdown;

const styles = StyleSheet.create({
  row: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4), paddingVertical: space(1) },
  total: { marginTop: space(2), paddingTop: space(3), borderTopWidth: 1, borderTopColor: colors.line },
  text: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  totalText: { fontFamily: fonts.sansBold, color: colors.ink },
});
