import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { nightsBetween } from '@/utils/date';
import { formatCurrency } from '@/utils/money';
import type OfferDef from '@/utils/shapes/offer-def';
import type * as Api from '@/utils/shapes/api-types';

type Props = { from: string; to: string; offer: OfferDef; breakdown?: Api.PriceBreakdown };

type Row = { label: string; amount?: number };

const euros = (cents?: number) => (cents === undefined ? undefined : cents / 100);

const Rows = ({ rows }: { rows: Row[] }) =>
  rows.map((row, index) => (
    <View key={`${index}-${row.label}`} style={styles.row}>
      <Text style={[styles.text, styles.label]}>{row.label}</Text>
      <Text style={[styles.text, styles.amount]}>{row.amount === undefined ? '' : formatCurrency(row.amount)}</Text>
    </View>
  ));

const OfferBreakdown = ({ from, to, offer, breakdown }: Props) => {
  const { t } = useI18n();
  const days = t('OverviewOffer.days', { smart_count: nightsBetween(from, to) });
  const charter: Row[] = breakdown
    ? [
        { label: days, amount: euros(breakdown.listPrice) },
        ...(breakdown.discount > 0 ? [{ label: t('OverviewOffer.discount'), amount: -breakdown.discount / 100 }] : []),
        ...breakdown.payNow.map(extra => ({ label: extra.name, amount: euros(extra.amount) })),
      ]
    : [{ label: days, amount: offer.amount }];
  const atBase: Row[] = breakdown
    ? [
        ...breakdown.atBase.map(extra => ({ label: extra.name, amount: euros(extra.amount) })),
        ...(breakdown.deposit ? [{ label: t('OverviewOffer.deposit'), amount: euros(breakdown.deposit) }] : []),
      ]
    : [];
  return (
    <View style={styles.breakdown}>
      <View>
        <Rows rows={charter} />
        <Rows
          rows={[
            { label: t('OverviewOffer.skippit.fees'), amount: offer.commission },
            { label: t('OverviewOffer.vat'), amount: offer.vat },
          ]}
        />
        <View style={[styles.row, styles.total]}>
          <Text style={[styles.text, styles.totalText]}>{t('OverviewOffer.total')}</Text>
          <Text style={[styles.text, styles.totalText]}>{formatCurrency(offer.total)}</Text>
        </View>
      </View>
      {breakdown && breakdown.included.length > 0 && (
        <Text style={styles.note}>{t('OverviewOffer.included', { extras: breakdown.included.map(extra => extra.name).join(', ') })}</Text>
      )}
      {atBase.length > 0 && (
        <View style={styles.marina}>
          <Text style={[styles.text, styles.totalText]}>{t('OverviewOffer.atBase')}</Text>
          <Text style={styles.note}>{t('OverviewOffer.atBase.explanation')}</Text>
          <Rows rows={atBase} />
        </View>
      )}
    </View>
  );
};

export default OfferBreakdown;

const styles = StyleSheet.create({
  label: { flex: 1 },
  amount: { fontFamily: fonts.sansBold, color: colors.ink },
  marina: { padding: space(4), gap: space(1), backgroundColor: colors.mist, borderRadius: radius.panel },
  breakdown: { gap: space(4) },
  row: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4), paddingVertical: space(1) },
  total: { marginTop: space(2), paddingTop: space(3), borderTopWidth: 1, borderTopColor: colors.line },
  text: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  totalText: { fontFamily: fonts.sansBold, color: colors.ink },
  note: { fontFamily: fonts.sans, fontSize: 13, lineHeight: 18, color: colors.muted },
});
