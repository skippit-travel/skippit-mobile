import { useState, type ReactNode } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { ChevronLeft, ChevronRight } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatDate, fromIsoDate, toIsoDate, todayIso } from '@/utils/date';

export type DateRange = [string | null, string | null];

type Props = {
  value: DateRange;
  onChange: (range: DateRange) => void;
  isDayDisabled?: (day: string) => boolean;
  rangeAfter?: (range: DateRange, day: string) => DateRange;
  noteOf?: (day: string) => string | undefined;
  children?: (month: Date) => ReactNode;
};

const weekdays = Array.from({ length: 7 }, (_, index) => new Date(2024, 0, 1 + index).toLocaleDateString('en-US', { weekday: 'short' }));

function monthDays(year: number, month: number) {
  const leading = (new Date(year, month, 1).getDay() + 6) % 7;
  const count = new Date(year, month + 1, 0).getDate();
  return [...Array<null>(leading).fill(null), ...Array.from({ length: count }, (_, index) => toIsoDate(new Date(year, month, index + 1)))];
}

function tripAfter([from, to]: DateRange, day: string): DateRange {
  if (!from || to || day <= from) return [day, null];
  return [from, day];
}

const DateRangeCalendar = ({ value, onChange, isDayDisabled, rangeAfter = tripAfter, noteOf, children }: Props) => {
  const { t } = useI18n();
  const today = todayIso();
  const opening = fromIsoDate(value[0] ?? today);
  const [shown, setShown] = useState(new Date(opening.getFullYear(), opening.getMonth(), 1));
  const now = new Date();
  const atFirstMonth = shown.getFullYear() === now.getFullYear() && shown.getMonth() === now.getMonth();
  const [from, to] = value;

  return (
    <View style={styles.calendar}>
      <View style={styles.header}>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('app.calendar.previous')}
          accessibilityState={{ disabled: atFirstMonth }}
          disabled={atFirstMonth}
          hitSlop={8}
          onPress={() => setShown(new Date(shown.getFullYear(), shown.getMonth() - 1, 1))}
          style={atFirstMonth && styles.disabled}
        >
          <ChevronLeft size={24} color={colors.ink} />
        </Pressable>
        <Text style={styles.month}>{shown.toLocaleDateString('en-US', { month: 'long', year: 'numeric' })}</Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('app.calendar.next')}
          hitSlop={8}
          onPress={() => setShown(new Date(shown.getFullYear(), shown.getMonth() + 1, 1))}
        >
          <ChevronRight size={24} color={colors.ink} />
        </Pressable>
      </View>
      <View style={styles.grid}>
        {weekdays.map(weekday => (
          <Text key={weekday} style={[styles.cell, styles.weekday]}>
            {weekday}
          </Text>
        ))}
        {monthDays(shown.getFullYear(), shown.getMonth()).map((day, index) => {
          if (!day) return <View key={`blank-${index}`} style={styles.cell} />;
          const disabled = day < today || !!isDayDisabled?.(day);
          const edge = day === from || day === to;
          const note = noteOf?.(day);
          const inside = !!from && !!to && day > from && day < to;
          return (
            <Pressable
              key={day}
              accessibilityRole="button"
              accessibilityLabel={formatDate(day, { weekday: 'long', month: 'long', day: 'numeric', year: 'numeric' })}
              accessibilityValue={{ text: note }}
              accessibilityState={{ disabled, selected: edge }}
              disabled={disabled}
              onPress={() => onChange(rangeAfter(value, day))}
              style={styles.cell}
            >
              <View style={[styles.day, inside && styles.inside, edge && styles.edge]}>
                <Text style={[styles.dayText, disabled && styles.dayDisabled, edge && styles.edgeText]}>{Number(day.slice(8))}</Text>
                {note && <Text style={[styles.note, edge && styles.edgeText]}>{note}</Text>}
              </View>
            </Pressable>
          );
        })}
      </View>
      {children?.(shown)}
    </View>
  );
};

export default DateRangeCalendar;

const styles = StyleSheet.create({
  calendar: { gap: space(3) },
  header: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  disabled: { opacity: 0.3 },
  month: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  grid: { flexDirection: 'row', flexWrap: 'wrap' },
  cell: { width: `${100 / 7}%`, aspectRatio: 1, alignItems: 'center', justifyContent: 'center' },
  weekday: {
    aspectRatio: undefined,
    paddingVertical: space(2),
    textAlign: 'center',
    fontFamily: fonts.sansSemiBold,
    fontSize: 12,
    color: colors.muted,
  },
  day: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center' },
  inside: { width: '100%', borderRadius: 0, backgroundColor: colors.tint },
  edge: { backgroundColor: colors.primary },
  dayText: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  note: { fontFamily: fonts.sans, fontSize: 10, lineHeight: 12, color: colors.muted },
  dayDisabled: { color: colors.line, textDecorationLine: 'line-through' },
  edgeText: { fontFamily: fonts.sansBold, color: colors.white },
});
