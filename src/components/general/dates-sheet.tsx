import { useState, type ReactNode } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import Button from '@/components/general/button';
import DateRangeCalendar, { type DateRange } from '@/components/general/date-range-calendar';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatShortDate } from '@/utils/date';

type Props = {
  visible: boolean;
  value: DateRange;
  onClose: () => void;
  onApply: (range: DateRange) => void;
  isDayDisabled?: (day: string) => boolean;
  onDraftChange?: (range: DateRange) => void;
};

type PickerProps = Omit<Props, 'visible' | 'onClose'> & { children?: ReactNode; submitLabel?: string };

export const DatesPicker = ({ value, onApply, isDayDisabled, onDraftChange, children, submitLabel }: PickerProps) => {
  const { t } = useI18n();
  const [draft, setDraft] = useState(value);
  const [from, to] = draft;
  function change(range: DateRange) {
    setDraft(range);
    onDraftChange?.(range);
  }
  const ends = [
    { label: t('public.search.filters.check-in'), date: from },
    { label: t('public.search.filters.check-out'), date: to },
  ];
  return (
    <>
      <ScrollView contentContainerStyle={[styles.body, !!children && styles.searchBody]}>
        {children}
        <View style={styles.summary}>
          {ends.map(end => (
            <View key={end.label} style={styles.end}>
              <Text style={styles.label}>{end.label}</Text>
              <Text style={[styles.value, !end.date && styles.placeholder]}>
                {end.date ? formatShortDate(end.date) : t('public.search.filters.add-date')}
              </Text>
            </View>
          ))}
        </View>
        <DateRangeCalendar value={draft} onChange={change} isDayDisabled={isDayDisabled} />
      </ScrollView>
      <SheetFooter>
        <View style={styles.action}>
          <Button variant="outline" label={t('app.dates.clear')} onPress={() => change([null, null])} />
        </View>
        <View style={styles.action}>
          <Button label={submitLabel ?? t('app.dates.done')} disabled={!from !== !to} onPress={() => onApply(draft)} />
        </View>
      </SheetFooter>
    </>
  );
};

const DatesSheet = ({ visible, onClose, ...props }: Props) => {
  const { t } = useI18n();
  return (
    <Sheet visible={visible} title={t('app.dates.title')} onClose={onClose}>
      <DatesPicker {...props} />
    </Sheet>
  );
};

export default DatesSheet;

const styles = StyleSheet.create({
  body: { gap: space(5), padding: space(5) },
  searchBody: { paddingVertical: space(2), gap: space(3) },
  summary: { flexDirection: 'row', borderWidth: 1, borderColor: colors.line, borderRadius: radius.control },
  end: { flex: 1, gap: space(0.5), paddingHorizontal: space(4), paddingVertical: space(3) },
  label: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.ink },
  value: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  placeholder: { color: colors.muted },
  action: { flex: 1 },
});
