import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { MapPin, X } from 'lucide-react-native';
import Button from '@/components/general/button';
import FieldFrame from '@/components/general/field-frame';
import PlaceSearchSheet from '@/components/search/place-search-sheet';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { placeHint } from '@/utils/place';
import type PlaceDef from '@/utils/shapes/place-def';

type Props = { label: string; addLabel: string; value: PlaceDef[]; error?: string; onChange: (places: PlaceDef[]) => void };

const PlacesField = ({ label, addLabel, value, error, onChange }: Props) => {
  const { t } = useI18n();
  const [adding, setAdding] = useState(false);
  return (
    <FieldFrame label={label} error={error}>
      {value.map(place => (
        <View key={place.ref} style={styles.place}>
          <MapPin size={16} color={colors.primary} />
          <View style={styles.text}>
            <Text style={styles.name}>{place.name}</Text>
            {place.ancestors.length > 0 && <Text style={styles.hint}>{placeHint(place)}</Text>}
          </View>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('places.remove', { name: place.name })}
            hitSlop={8}
            onPress={() => onChange(value.filter(item => item.ref !== place.ref))}
          >
            <X size={18} color={colors.muted} />
          </Pressable>
        </View>
      ))}
      <Button variant="outline" label={addLabel} onPress={() => setAdding(true)} />
      <PlaceSearchSheet
        visible={adding}
        title={addLabel}
        setup
        onClose={() => setAdding(false)}
        onChange={place => {
          if (place && !value.some(item => item.ref === place.ref)) onChange([...value, place]);
          setAdding(false);
        }}
      />
    </FieldFrame>
  );
};

export default PlacesField;

const styles = StyleSheet.create({
  place: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    paddingHorizontal: space(3),
    paddingVertical: space(2.5),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
  },
  text: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.sans, fontSize: 15, color: colors.ink },
  hint: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
