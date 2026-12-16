import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { ChevronRight, MapPin } from 'lucide-react-native';
import type { DateRange } from '@/components/general/date-range-calendar';
import { DatesPicker } from '@/components/general/dates-sheet';
import GuestsField from '@/components/general/guests-field';
import Sheet from '@/components/general/sheet';
import PlaceSearchSheet from '@/components/search/place-search-sheet';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type { Product } from '@/utils/search';
import type PlaceDef from '@/utils/shapes/place-def';

type Search = { place: PlaceDef | null; guests: number; dates: DateRange };
type Props = { product: Product; value: Search; visible: boolean; onClose: () => void; onApply: (value: Search) => void };

function SearchForm({ product, value, onApply }: Pick<Props, 'product' | 'value' | 'onApply'>) {
  const { t } = useI18n();
  const [place, setPlace] = useState(value.place);
  const [guests, setGuests] = useState(value.guests);
  const [choosingPlace, setChoosingPlace] = useState(false);

  return (
    <>
      <DatesPicker value={value.dates} submitLabel={t('search.filters.submit')} onApply={dates => onApply({ place, guests, dates })}>
        <View style={styles.group}>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('public.search.filters.location')}
            onPress={() => setChoosingPlace(true)}
            style={({ pressed }) => [styles.place, pressed && styles.pressed]}
          >
            <MapPin size={20} color={colors.marine} />
            <View style={styles.text}>
              <Text style={styles.label}>{t('public.search.filters.location')}</Text>
              <Text numberOfLines={1} style={styles.value}>
                {place?.name ?? t('places.anywhere')}
              </Text>
            </View>
            <ChevronRight size={20} color={colors.muted} />
          </Pressable>
          <GuestsField value={guests} onChange={setGuests} />
        </View>
      </DatesPicker>
      <PlaceSearchSheet
        visible={choosingPlace}
        title={t('public.search.filters.location')}
        product={product}
        anyLabel={t('places.anywhere')}
        selected={place}
        onClose={() => setChoosingPlace(false)}
        onChange={next => {
          setPlace(next);
          setChoosingPlace(false);
        }}
      />
    </>
  );
}

export default function SearchSheet({ visible, onClose, ...props }: Props) {
  const { t } = useI18n();
  return (
    <Sheet visible={visible} title={t('app.search.edit')} onClose={onClose}>
      <SearchForm {...props} />
    </Sheet>
  );
}

const styles = StyleSheet.create({
  group: { borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel, overflow: 'hidden' },
  place: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    paddingHorizontal: space(4),
    paddingVertical: space(3),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  pressed: { backgroundColor: colors.mist },
  text: { flex: 1, gap: space(0.5) },
  label: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.ink },
  value: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
});
