import { useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, View } from 'react-native';
import { Check } from 'lucide-react-native';
import Sheet from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import type { Option } from '@/utils/search';

type Props = {
  visible: boolean;
  title: string;
  options: Option[];
  value: Option | null;
  anyLabel?: string;
  onClose: () => void;
  onChange: (option: Option | null) => void;
};

const LocationList = ({ options, value, anyLabel, onChange }: Omit<Props, 'visible' | 'title' | 'onClose'>) => {
  const { t } = useI18n();
  const [query, setQuery] = useState('');
  const term = query.trim().toLowerCase();
  const matches = options.filter(option => option.label.toLowerCase().includes(term));
  const rows: (Option | null)[] = term || !anyLabel ? matches : [null, ...matches];
  return (
    <>
      <View style={styles.search}>
        <TextField label={t('home.search.where.search')} value={query} onChangeText={setQuery} autoCapitalize="words" />
      </View>
      <FlatList
        data={rows}
        keyExtractor={option => option?.value ?? ''}
        keyboardShouldPersistTaps="handled"
        ListEmptyComponent={<Text style={styles.empty}>{t('home.search.where.empty')}</Text>}
        renderItem={({ item }) => {
          const selected = (item?.value ?? null) === (value?.value ?? null);
          const label = item?.label ?? anyLabel ?? '';
          return (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={label}
              accessibilityState={{ selected }}
              onPress={() => onChange(item)}
              style={({ pressed }) => [styles.row, pressed && styles.pressed]}
            >
              <Text style={[styles.label, selected && styles.selected]}>{label}</Text>
              {selected && <Check size={20} color={colors.primary} />}
            </Pressable>
          );
        }}
      />
    </>
  );
};

const LocationSheet = ({ visible, title, onClose, ...props }: Props) => (
  <Sheet visible={visible} title={title} onClose={onClose}>
    <LocationList {...props} />
  </Sheet>
);

export default LocationSheet;

const styles = StyleSheet.create({
  search: { padding: space(5), paddingBottom: space(2) },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: space(5),
    paddingVertical: space(4),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  pressed: { backgroundColor: colors.tint },
  label: { fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  selected: { fontFamily: fonts.sansBold, color: colors.ink },
  empty: { padding: space(5), fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
});
