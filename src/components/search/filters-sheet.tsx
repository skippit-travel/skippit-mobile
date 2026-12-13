import { useState, type ReactNode } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import Button from '@/components/general/button';
import CheckboxField from '@/components/general/checkbox-field';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { defaultFilters, licenceTypes, sortOptions, type Option, type Product, type SearchFilters } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';

type Props = {
  visible: boolean;
  product: Product;
  value: SearchFilters;
  priceBasis: Api.PriceBasis;
  languages: Option[];
  categories: Option[];
  onClose: () => void;
  onApply: (filters: SearchFilters) => void;
};

const toggled = (list: string[], value: string) => (list.includes(value) ? list.filter(item => item !== value) : [...list, value]);

const Group = ({ title, children }: { title: string; children: ReactNode }) => (
  <View style={styles.group}>
    <Text accessibilityRole="header" style={styles.legend}>
      {title}
    </Text>
    {children}
  </View>
);

const FiltersForm = ({ product, value, priceBasis, languages, categories, onApply }: Omit<Props, 'visible' | 'onClose'>) => {
  const { t } = useI18n();
  const [draft, setDraft] = useState(value);
  const set = <K extends keyof SearchFilters>(field: K, fieldValue: SearchFilters[K]) =>
    setDraft(current => ({ ...current, [field]: fieldValue }));
  const skipper = product === 'SKIPPER';
  return (
    <>
      <ScrollView contentContainerStyle={styles.body} keyboardShouldPersistTaps="handled">
        <Group title={t('public.search.sort.title')}>
          {sortOptions.map(option => {
            const checked = draft.sort === option;
            return (
              <Pressable
                key={option}
                accessibilityRole="radio"
                accessibilityLabel={t(option)}
                accessibilityState={{ checked }}
                onPress={() => set('sort', option)}
                style={styles.radioRow}
              >
                <View style={[styles.radio, checked && styles.radioChecked]}>{checked && <View style={styles.radioDot} />}</View>
                <Text style={styles.optionLabel}>{t(option)}</Text>
              </Pressable>
            );
          })}
        </Group>
        {skipper && (
          <Group title={t('public.search.filters.licence-type')}>
            {licenceTypes.map(type => (
              <CheckboxField
                key={type}
                label={t(type)}
                checked={draft.licenceTypes.includes(type)}
                onChange={() => set('licenceTypes', toggled(draft.licenceTypes, type))}
              />
            ))}
          </Group>
        )}
        {!skipper && categories.length > 0 && (
          <Group title={t('public.search.filters.boat-type')}>
            {categories.map(category => (
              <CheckboxField
                key={category.value}
                label={category.label}
                checked={draft.categories.includes(category.value)}
                onChange={() => set('categories', toggled(draft.categories, category.value))}
              />
            ))}
          </Group>
        )}
        {skipper && languages.length > 0 && (
          <Group title={t('public.search.filters.languages')}>
            {languages.map(language => (
              <CheckboxField
                key={language.value}
                label={language.label}
                checked={draft.languages.includes(language.value)}
                onChange={() => set('languages', toggled(draft.languages, language.value))}
              />
            ))}
          </Group>
        )}
        <Group title={t(`public.search.filters.price.${priceBasis}`)}>
          <View style={styles.prices}>
            <View style={styles.price}>
              <TextField
                label={t('SearchLayout.priceFrom')}
                keyboardType="number-pad"
                value={draft.priceFrom}
                placeholder={t('public.search.filters.price.any')}
                onChangeText={text => set('priceFrom', text)}
              />
            </View>
            <View style={styles.price}>
              <TextField
                label={t('SearchLayout.priceTo')}
                keyboardType="number-pad"
                value={draft.priceTo}
                placeholder={t('public.search.filters.price.any')}
                onChangeText={text => set('priceTo', text)}
              />
            </View>
          </View>
        </Group>
      </ScrollView>
      <SheetFooter>
        <View style={styles.action}>
          <Button variant="outline" label={t('app.filters.clear')} onPress={() => setDraft(defaultFilters)} />
        </View>
        <View style={styles.action}>
          <Button label={t('search.filters.submit')} onPress={() => onApply(draft)} />
        </View>
      </SheetFooter>
    </>
  );
};

const FiltersSheet = ({ visible, onClose, ...props }: Props) => {
  const { t } = useI18n();
  return (
    <Sheet visible={visible} title={t('public.search.filters.toggle')} onClose={onClose}>
      <FiltersForm {...props} />
    </Sheet>
  );
};

export default FiltersSheet;

const styles = StyleSheet.create({
  body: { gap: space(7), padding: space(5) },
  group: { gap: space(3) },
  legend: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
  radioRow: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  radio: {
    width: 22,
    height: 22,
    borderRadius: 11,
    borderWidth: 1.5,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  radioChecked: { borderColor: colors.primary },
  radioDot: { width: 12, height: 12, borderRadius: 6, backgroundColor: colors.primary },
  optionLabel: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  prices: { flexDirection: 'row', gap: space(3) },
  price: { flex: 1 },
  action: { flex: 1 },
});
