import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { MapPin, Trash2 } from 'lucide-react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import CheckboxField from '@/components/general/checkbox-field';
import type { DateRange } from '@/components/general/date-range-calendar';
import DatesSheet from '@/components/general/dates-sheet';
import FieldFrame from '@/components/general/field-frame';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import PlaceSearchSheet from '@/components/search/place-search-sheet';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatShortDate } from '@/utils/date';
import { placeHint } from '@/utils/place';
import type * as Api from '@/utils/shapes/api-types';
import type PlaceDef from '@/utils/shapes/place-def';

const DAYS: Api.DayOfWeek[] = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;

const toDto = (schedule: Api.OwnerYachtSchedule): Api.OwnerScheduleDto => ({
  departure: schedule.departure.ref,
  checkInDays: schedule.checkInDays,
  checkOutDays: schedule.checkOutDays,
  checkInTime: schedule.checkInTime ?? '17:00',
  checkOutTime: schedule.checkOutTime ?? '09:00',
  minNights: schedule.minNights,
  validFrom: schedule.validFrom,
  validTo: schedule.validTo,
  weeklyRates: schedule.weeklyRates,
});

const daysOf = (indexes: number[]) => [...indexes].sort().map(index => DAYS[index]);

const Departures = ({ id, yacht, editable, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const canEdit = editable('BOOKING');
  const [departure, setDeparture] = useState<PlaceDef>();
  const [choosing, setChoosing] = useState(false);
  const [checkIn, setCheckIn] = useState<number[]>([]);
  const [checkOut, setCheckOut] = useState<number[]>([]);
  const [checkInTime, setCheckInTime] = useState('17:00');
  const [checkOutTime, setCheckOutTime] = useState('09:00');
  const [minNights, setMinNights] = useState('');
  const minNightsInvalid = minNights.trim() !== '' && !/^[1-9]\d*$/.test(minNights.trim());
  const [season, setSeason] = useState<DateRange>([null, null]);
  const [pickingSeason, setPickingSeason] = useState(false);
  const [weeklyRates, setWeeklyRates] = useState(false);
  const dayOptions = DAYS.map((day, index) => ({ value: index, label: t(`yachts.day.${day}`) }));
  const days = (list: Api.DayOfWeek[]) => list.map(day => t(`yachts.day.${day}`)).join(', ');
  const timesValid = TIME.test(checkInTime) && TIME.test(checkOutTime);
  const [from, to] = season;

  const save = (schedules: Api.OwnerScheduleDto[]) =>
    run(async () => {
      await api.put(paths.ownerYachtSchedules(id), schedules);
      await reload();
    });

  async function onAdd() {
    if (!departure || !checkIn.length || !timesValid || minNightsInvalid) return;
    const added = await save([
      ...yacht.schedules.map(toDto),
      {
        departure: departure.ref,
        checkInDays: daysOf(checkIn),
        checkOutDays: daysOf(checkOut.length ? checkOut : checkIn),
        checkInTime,
        checkOutTime,
        minNights: minNights.trim() ? Number(minNights) : undefined,
        validFrom: from ?? undefined,
        validTo: to ?? undefined,
        weeklyRates,
      },
    ]);
    if (!added) return;
    setDeparture(undefined);
    setCheckIn([]);
    setCheckOut([]);
    setMinNights('');
    setSeason([null, null]);
    setWeeklyRates(false);
  }

  return (
    <AuthScreen title={t('yachts.departures.title')} subtitle={t('yachts.departures.help')}>
      <View style={authStyles.form}>
        {yacht.schedules.length === 0 && <Paragraph>{t('yachts.departures.empty')}</Paragraph>}
        {yacht.schedules.map((schedule, index) => (
          <View
            key={`${schedule.departure.ref}-${schedule.validFrom ?? ''}-${index}`}
            accessibilityLabel={schedule.departure.name}
            style={styles.row}
          >
            <View style={styles.texts}>
              <Text style={styles.name}>{schedule.departure.name}</Text>
              <Text style={styles.hint}>
                {t('yachts.departures.summary', {
                  checkIn: days(schedule.checkInDays),
                  checkOut: days(schedule.checkOutDays),
                  nights: schedule.minNights ?? 1,
                })}
                {(schedule.validFrom || schedule.validTo) && ` · ${schedule.validFrom ?? '…'} – ${schedule.validTo ?? '…'}`}
              </Text>
            </View>
            {canEdit && (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('yachts.departures.remove', { name: schedule.departure.name })}
                hitSlop={8}
                disabled={saving}
                onPress={() => save(yacht.schedules.filter((_, at) => at !== index).map(toDto))}
              >
                <Trash2 size={18} color={colors.danger} />
              </Pressable>
            )}
          </View>
        ))}
        <Alert tone="error" messages={errors} />
        {canEdit && (
          <>
            <FieldFrame label={t('yachts.departures.point')}>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('yachts.departures.point')}
                accessibilityValue={{ text: departure?.name ?? t('yachts.departures.choose') }}
                onPress={() => setChoosing(true)}
                style={styles.control}
              >
                <MapPin size={16} color={colors.muted} />
                <View style={styles.texts}>
                  <Text style={[styles.value, !departure && styles.placeholder]}>{departure?.name ?? t('yachts.departures.choose')}</Text>
                  {departure && departure.ancestors.length > 0 && <Text style={styles.hint}>{placeHint(departure)}</Text>}
                </View>
              </Pressable>
            </FieldFrame>
            <SelectField multiple label={t('yachts.departures.checkInDays')} options={dayOptions} value={checkIn} onChange={setCheckIn} />
            <SelectField
              multiple
              label={t('yachts.departures.checkOutDays')}
              options={dayOptions}
              value={checkOut}
              onChange={setCheckOut}
            />
            <TextField
              label={t('yachts.departures.checkInTime')}
              value={checkInTime}
              onChangeText={setCheckInTime}
              keyboardType="numbers-and-punctuation"
              error={TIME.test(checkInTime) ? undefined : 'app.yachts.time.invalid'}
            />
            <TextField
              label={t('yachts.departures.checkOutTime')}
              value={checkOutTime}
              onChangeText={setCheckOutTime}
              keyboardType="numbers-and-punctuation"
              error={TIME.test(checkOutTime) ? undefined : 'app.yachts.time.invalid'}
            />
            <TextField
              label={t('yachts.departures.minNights')}
              value={minNights}
              onChangeText={setMinNights}
              keyboardType="number-pad"
              error={minNightsInvalid ? 'app.yachts.number.whole' : undefined}
            />
            <FieldFrame label={t('app.yachts.season')} hint={t('app.yachts.optional')}>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('app.yachts.season')}
                accessibilityValue={{ text: from && to ? `${formatShortDate(from)} – ${formatShortDate(to)}` : t('app.yachts.anyDates') }}
                onPress={() => setPickingSeason(true)}
                style={styles.control}
              >
                <Text style={[styles.value, !from && styles.placeholder]}>
                  {from && to ? `${formatShortDate(from)} – ${formatShortDate(to)}` : t('app.yachts.anyDates')}
                </Text>
              </Pressable>
            </FieldFrame>
            <CheckboxField label={t('yachts.departures.weeklyRates')} checked={weeklyRates} onChange={setWeeklyRates} />
            <Button label={t('yachts.departures.add')} onPress={onAdd} disabled={saving || !departure || !checkIn.length || !timesValid} />
            <PlaceSearchSheet
              visible={choosing}
              title={t('yachts.departures.point')}
              setup
              onClose={() => setChoosing(false)}
              onChange={place => {
                setDeparture(place ?? undefined);
                setChoosing(false);
              }}
            />
            <DatesSheet
              visible={pickingSeason}
              value={season}
              onClose={() => setPickingSeason(false)}
              onApply={range => {
                setSeason(range);
                setPickingSeason(false);
              }}
            />
          </>
        )}
      </View>
    </AuthScreen>
  );
};

export default function YachtDeparturesScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Departures id={id} {...editing} />}</YachtScreen>;
}

const styles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    padding: space(3),
    borderRadius: radius.control,
    backgroundColor: colors.tint,
  },
  texts: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  hint: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  control: {
    minHeight: 48,
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(2),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
    paddingHorizontal: space(3.5),
    paddingVertical: space(2.5),
    backgroundColor: colors.white,
  },
  value: { fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  placeholder: { color: colors.muted },
});
