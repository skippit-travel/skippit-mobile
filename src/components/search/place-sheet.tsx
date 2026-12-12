import { useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, View } from 'react-native';
import { Check } from 'lucide-react-native';
import Sheet from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

export type PlaceOption = { value: string; label: string; hint?: string };

type ListProps = {
  options: PlaceOption[];
  selected?: string | null;
  anyLabel?: string;
  search?: { value: string; onChange: (query: string) => void };
  loading?: boolean;
  onChange: (value: string | null) => void;
};

type Props = ListProps & { visible: boolean; title: string; onClose: () => void };

const PlaceList = ({ options, selected, anyLabel, search, loading, onChange }: ListProps) => {
  const { t } = useI18n();
  const [localQuery, setLocalQuery] = useState('');
  const query = search?.value ?? localQuery;
  const term = query.trim().toLowerCase();
  const matches = search ? options : options.filter(option => option.label.toLowerCase().includes(term));
  const rows: (PlaceOption | null)[] = term || !anyLabel ? matches : [null, ...matches];
  return (
    <>
      <View style={styles.search}>
        <TextField label={t('places.search')} value={query} onChangeText={search?.onChange ?? setLocalQuery} autoCapitalize="words" />
      </View>
      <FlatList
        data={rows}
        keyExtractor={option => option?.value ?? ''}
        keyboardShouldPersistTaps="handled"
        ListEmptyComponent={loading ? undefined : <Text style={styles.empty}>{t('places.empty')}</Text>}
        renderItem={({ item }) => {
          const isSelected = item ? item.value === selected : selected === null;
          const label = item?.label ?? anyLabel ?? '';
          return (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={item?.hint ? `${label}, ${item.hint}` : label}
              accessibilityState={{ selected: isSelected }}
              onPress={() => onChange(item?.value ?? null)}
              style={({ pressed }) => [styles.row, pressed && styles.pressed]}
            >
              <View style={styles.text}>
                <Text style={[styles.label, isSelected && styles.selected]}>{label}</Text>
                {item?.hint ? <Text style={styles.hint}>{item.hint}</Text> : null}
              </View>
              {isSelected && <Check size={20} color={colors.primary} />}
            </Pressable>
          );
        }}
      />
    </>
  );
};

const PlaceSheet = ({ visible, title, onClose, ...props }: Props) => (
  <Sheet visible={visible} title={title} onClose={onClose}>
    <PlaceList {...props} />
  </Sheet>
);

export default PlaceSheet;

const styles = StyleSheet.create({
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
  text: { flex: 1, gap: space(0.5) },
  label: { fontFamily: fonts.sans, fontSize: 16, color: colors.body },
  selected: { fontFamily: fonts.sansBold, color: colors.ink },
  hint: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  empty: { padding: space(5), fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
});
