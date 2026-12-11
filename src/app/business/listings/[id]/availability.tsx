import { useState } from 'react';
import { ActivityIndicator, StyleSheet, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import DailyPriceSheet from '@/components/business/daily-price-sheet';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import DateRangeCalendar, { type DateRange } from '@/components/general/date-range-calendar';
import RequestFailed from '@/components/general/request-failed';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';
import { toIsoDate, todayIso } from '@/utils/date';
import type AvailabilityDef from '@/utils/shapes/availability-def';

const noDays: DateRange = [null, null];

const daysAfter = ([from, to]: DateRange, day: string): DateRange => {
  if (!from || to) return [day, null];
  return day < from ? [day, from] : [from, day];
};

const later = (a: string, b: string) => (a > b ? a : b);

export default function AvailabilityScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { data, error: loadError, mutate } = useSWR<AvailabilityDef, Error>(paths.businessSkipperAvailability(id));
  const { saving, error, save } = useSaving();
  const [days, setDays] = useState(noDays);
  const [from, to] = days;
  const prices = new Map(data?.dates?.map(({ date, amountFinal }) => [date, `€${(amountFinal / 100).toFixed(amountFinal % 100 ? 2 : 0)}`]));

  const change = (request: () => Promise<unknown>) =>
    save(async () => {
      await request();
      await mutate();
    }, 'settings.personal.save.failed');

  const onClear = () =>
    confirm(t('AvailabilityCalendar.confirm.message'), t('AvailabilityCalendar.clear'), () =>
      change(() => api.del(paths.businessSkipperAvailability(id)))
    );

  function onMonth(month: Date) {
    const end = new Date(month.getFullYear(), month.getMonth() + 1, 0);
    setDays([later(todayIso(), toIsoDate(month)), toIsoDate(end)]);
  }

  function onSeason(month: Date) {
    const lastDay = new Date(month.getFullYear(), month.getMonth() + 13, 0);
    const end = new Date(month.getFullYear(), month.getMonth() + 12, Math.min(new Date().getDate(), lastDay.getDate()));
    setDays([todayIso(), toIsoDate(end)]);
  }

  return (
    <AuthScreen title={t('ListingAvailabilityPage.title')} subtitle={t('app.availability.hint')}>
      {!data && !loadError && <ActivityIndicator color={colors.primary} />}
      {loadError && <RequestFailed onRetry={() => mutate()} />}
      {data && (
        <View style={authStyles.form}>
          <Alert tone="error" messages={error ? [t(error)] : []} />
          <DateRangeCalendar value={days} onChange={setDays} rangeAfter={daysAfter} noteOf={day => prices.get(day)}>
            {month => (
              <View style={styles.actions}>
                <View style={styles.row}>
                  <View style={styles.action}>
                    <Button
                      variant="outline"
                      label={t('AvailabilityCalendar.select.month')}
                      onPress={() => onMonth(month)}
                      disabled={saving}
                    />
                  </View>
                  <View style={styles.action}>
                    <Button
                      variant="outline"
                      label={t('AvailabilityCalendar.select.season')}
                      onPress={() => onSeason(month)}
                      disabled={saving}
                    />
                  </View>
                </View>
                <Button variant="outline" label={t('AvailabilityCalendar.clear')} onPress={onClear} disabled={saving} />
              </View>
            )}
          </DateRangeCalendar>
          {from && to && !saving && (
            <DailyPriceSheet
              from={from}
              to={to}
              onClose={() => setDays(noDays)}
              onSave={price => {
                setDays(noDays);
                change(() => api.post(paths.businessSkipperAvailabilityDates(id), undefined, { startDate: from, endDate: to, ...price }));
              }}
              onRemove={() => {
                setDays(noDays);
                change(() => api.del(paths.businessSkipperAvailabilityDates(id), { startDate: from, endDate: to }));
              }}
            />
          )}
        </View>
      )}
    </AuthScreen>
  );
}

const styles = StyleSheet.create({
  actions: { gap: space(3) },
  row: { flexDirection: 'row', gap: space(3) },
  action: { flex: 1 },
});
