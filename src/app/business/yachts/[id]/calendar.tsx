import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { Trash2 } from 'lucide-react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import DateRangeCalendar, { type DateRange } from '@/components/general/date-range-calendar';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatShortDate, fromIsoDate, nightsBetween, toIsoDate } from '@/utils/date';
import { formatCurrency } from '@/utils/money';

const noDays: DateRange = [null, null];

const daysAfter = ([from, to]: DateRange, day: string): DateRange => {
  if (!from || to) return [day, null];
  return day < from ? [day, from] : [from, day];
};

const datesFrom = (from: string, to: string) => {
  const start = fromIsoDate(from);
  return Array.from({ length: nightsBetween(from, to) + 1 }, (_, index) =>
    toIsoDate(new Date(start.getFullYear(), start.getMonth(), start.getDate() + index))
  );
};

const optional = (value: string) => (value.trim() ? Number(value) : undefined);

type Row = { key: string; label: string; removeLabel?: string; onRemove?: () => void };

const Calendar = ({ id, yacht, editable, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const canEdit = editable('BOOKING');
  const [days, setDays] = useState(noDays);
  const [amount, setAmount] = useState('');
  const [minDays, setMinDays] = useState(yacht.minDays === undefined ? '' : String(yacht.minDays));
  const [maxDays, setMaxDays] = useState(yacht.maxDays === undefined ? '' : String(yacht.maxDays));
  const [from, to] = days;
  const notWhole = (value: string) => value.trim() !== '' && !/^[1-9]\d*$/.test(value.trim());
  const amountInvalid = notWhole(amount);
  const limitsInvalid = notWhole(minDays) || notWhole(maxDays);
  const end = to ?? from;
  const rates = new Map(yacht.rates.flatMap(rate => datesFrom(rate.from, rate.to).map(day => [day, formatCurrency(rate.amount / 100)] as const)));

  const change = (request: () => Promise<unknown>) =>
    run(async () => {
      await request();
      await reload();
    });

  async function onRate() {
    if (!from || !end || !amount.trim() || amountInvalid) return;
    if (await change(() => api.put(paths.ownerYachtRates(id), { from, to: end, amount: Number(amount.trim()) * 100 }))) {
      setDays(noDays);
      setAmount('');
    }
  }

  async function onBlock() {
    if (!from || !end) return;
    if (await change(() => api.post(paths.ownerYachtBlocks(id), { from, to: end }))) setDays(noDays);
  }

  const list = (title: string, empty: string, rows: Row[]) => (
    <View style={styles.list}>
      <Text accessibilityRole="header" style={styles.title}>
        {title}
      </Text>
      {rows.length === 0 && <Paragraph>{empty}</Paragraph>}
      {rows.map(row => (
        <View key={row.key} style={styles.row}>
          <Text style={styles.rowText}>{row.label}</Text>
          {canEdit && row.onRemove && (
            <Pressable accessibilityRole="button" accessibilityLabel={row.removeLabel} hitSlop={8} disabled={saving} onPress={row.onRemove}>
              <Trash2 size={18} color={colors.danger} />
            </Pressable>
          )}
        </View>
      ))}
    </View>
  );

  return (
    <AuthScreen title={t('yachts.calendar')} subtitle={t('yachts.calendarHelp')}>
      <View style={authStyles.form}>
        <Alert tone="error" messages={errors} />
        {canEdit && (
          <>
            <Paragraph>{t('app.yachts.datesHint')}</Paragraph>
            <DateRangeCalendar value={days} onChange={setDays} rangeAfter={daysAfter} noteOf={day => rates.get(day)} />
            <TextField
              label={t('yachts.rates.amount')}
              value={amount}
              onChangeText={setAmount}
              keyboardType="number-pad"
              error={amountInvalid ? 'app.yachts.number.whole' : undefined}
            />
            <Button label={t('yachts.rates.add')} onPress={onRate} disabled={saving || !from || !amount.trim() || amountInvalid} />
            <Button variant="outline" label={t('yachts.blocks.add')} onPress={onBlock} disabled={saving || !from} />
          </>
        )}
        {list(
          t('yachts.rates.title'),
          t('yachts.rates.empty'),
          yacht.rates.map(rate => ({
            key: rate.from,
            label: t('yachts.rates.row', {
              from: formatShortDate(rate.from),
              to: formatShortDate(rate.to),
              amount: formatCurrency(rate.amount / 100),
            }),
            removeLabel: t('yachts.rates.clear', { from: formatShortDate(rate.from), to: formatShortDate(rate.to) }),
            onRemove: () => change(() => api.del(paths.ownerYachtRates(id), { from: rate.from, to: rate.to })),
          }))
        )}
        {list(
          t('yachts.blocks.title'),
          t('yachts.blocks.empty'),
          yacht.blocks.map(block => ({
            key: String(block.id),
            label: `${formatShortDate(block.from)} – ${formatShortDate(block.to)}`,
            removeLabel: t('yachts.blocks.remove', { from: formatShortDate(block.from) }),
            onRemove: () => change(() => api.del(paths.ownerYachtBlock(id, block.id))),
          }))
        )}
        <Text accessibilityRole="header" style={styles.title}>
          {t('yachts.limits.title')}
        </Text>
        {canEdit ? (
          <>
            <TextField
              label={t('yachts.limits.min')}
              value={minDays}
              onChangeText={setMinDays}
              keyboardType="number-pad"
              error={notWhole(minDays) ? 'app.yachts.number.whole' : undefined}
            />
            <TextField
              label={t('yachts.limits.max')}
              value={maxDays}
              onChangeText={setMaxDays}
              keyboardType="number-pad"
              error={notWhole(maxDays) ? 'app.yachts.number.whole' : undefined}
            />
            <Button
              variant="outline"
              label={t('yachts.save')}
              accessibilityLabel={`${t('yachts.save')}: ${t('yachts.limits.title')}`}
              onPress={() => change(() => api.put(paths.ownerYachtLimits(id), { minDays: optional(minDays), maxDays: optional(maxDays) }))}
              disabled={saving || limitsInvalid}
            />
          </>
        ) : (
          <Paragraph>{t('yachts.limits.read', { min: yacht.minDays ?? '–', max: yacht.maxDays ?? '–' })}</Paragraph>
        )}
      </View>
    </AuthScreen>
  );
};

export default function YachtCalendarScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Calendar id={id} {...editing} />}</YachtScreen>;
}

const styles = StyleSheet.create({
  list: { gap: space(2) },
  title: { fontFamily: fonts.display, fontSize: 18, color: colors.ink },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    paddingHorizontal: space(3),
    paddingVertical: space(2.5),
    borderRadius: radius.control,
    backgroundColor: colors.tint,
  },
  rowText: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.body },
});
