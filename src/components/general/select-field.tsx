import { useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, View } from 'react-native';
import { Check, ChevronDown } from 'lucide-react-native';
import Button from '@/components/general/button';
import FieldFrame from '@/components/general/field-frame';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';

export type SelectOption = { label: string; value: number };

type Props = {
  label: string;
  hint?: string;
  placeholder?: string;
  options: SelectOption[];
  value: number[];
  error?: string;
  multiple?: boolean;
  onChange: (value: number[]) => void;
};

const SEARCH_FROM = 10;

type ListProps = Pick<Props, 'options' | 'value' | 'multiple' | 'onChange'> & { onClose: () => void };

const OptionsList = ({ options, value, multiple, onChange, onClose }: ListProps) => {
  const { t } = useI18n();
  const [query, setQuery] = useState('');
  const matches = options.filter(option => option.label.toLowerCase().includes(query.trim().toLowerCase()));

  function onPick(picked: number) {
    if (!multiple) {
      onChange([picked]);
      return onClose();
    }
    onChange(value.includes(picked) ? value.filter(item => item !== picked) : [...value, picked]);
  }

  return (
    <>
      {options.length >= SEARCH_FROM && (
        <View style={styles.search}>
          <TextField label={t('options.search')} value={query} onChangeText={setQuery} />
        </View>
      )}
      <FlatList
        data={matches}
        keyExtractor={option => String(option.value)}
        keyboardShouldPersistTaps="handled"
        ListEmptyComponent={<Text style={styles.empty}>{t('options.empty')}</Text>}
        renderItem={({ item }) => {
          const checked = value.includes(item.value);
          return (
            <Pressable
              accessibilityRole={multiple ? 'checkbox' : 'radio'}
              accessibilityLabel={item.label}
              accessibilityState={{ checked }}
              onPress={() => onPick(item.value)}
              style={({ pressed }) => [styles.row, pressed && styles.pressed]}
            >
              <Text style={[styles.option, checked && styles.chosen]}>{item.label}</Text>
              {checked && <Check size={20} color={colors.primary} />}
            </Pressable>
          );
        }}
      />
      {multiple && (
        <SheetFooter>
          <View style={styles.action}>
            <Button
              variant="outline"
              label={t('app.select.all')}
              onPress={() => onChange(options.map(option => option.value))}
              disabled={value.length === options.length}
            />
          </View>
          <View style={styles.action}>
            <Button label={t('settings.done')} onPress={onClose} />
          </View>
        </SheetFooter>
      )}
    </>
  );
};

const SelectField = ({ label, hint, placeholder, options, value, error, multiple, onChange }: Props) => {
  const { t } = useI18n();
  const [open, setOpen] = useState(false);
  const labels = options.filter(option => value.includes(option.value)).map(option => option.label);
  const text = multiple && options.length > 1 && labels.length === options.length ? t('options.all') : labels.join(', ');
  const emptyText = placeholder ?? t('app.select.placeholder');
  const onClose = () => setOpen(false);
  return (
    <FieldFrame label={label} hint={hint} error={error}>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        accessibilityValue={{ text: text || emptyText }}
        onPress={() => setOpen(true)}
        style={({ pressed }) => [styles.control, pressed && styles.pressed, error !== undefined && styles.invalid]}
      >
        <Text style={[styles.value, !text && styles.placeholder]}>{text || emptyText}</Text>
        <ChevronDown size={18} color={colors.muted} />
      </Pressable>
      <Sheet visible={open} title={label} onClose={onClose}>
        <OptionsList options={options} value={value} multiple={multiple} onChange={onChange} onClose={onClose} />
      </Sheet>
    </FieldFrame>
  );
};

export default SelectField;

const styles = StyleSheet.create({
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
  invalid: { borderColor: colors.danger },
  value: { flex: 1, fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  placeholder: { color: colors.muted },
  search: { padding: space(5), paddingBottom: space(2) },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: space(3),
    paddingHorizontal: space(5),
    paddingVertical: space(4),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  pressed: { backgroundColor: colors.tint },
  option: { flex: 1, fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  chosen: { fontFamily: fonts.sansBold, color: colors.ink },
  empty: { padding: space(5), fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
  action: { flex: 1 },
});
