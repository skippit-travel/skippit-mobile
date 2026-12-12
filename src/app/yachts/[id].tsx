import { StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { MapPin } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import { Heading } from '@/components/general/typography';
import ChipList from '@/components/product/chip-list';
import FactList from '@/components/product/fact-list';
import Gallery from '@/components/product/gallery';
import LocationMap from '@/components/product/location-map';
import ProductScreen, { ProductLoading, type TripParams } from '@/components/product/product-screen';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatTime } from '@/utils/date';
import type YachtDef from '@/utils/shapes/yacht-def';

export default function YachtProfileScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<TripParams>();
  const {
    data: yacht,
    error,
    mutate,
  } = useSWR<YachtDef, Error>([paths.productYacht(params.id), { from: params.from, to: params.to }], {
    keepPreviousData: true,
  });
  if (!yacht) return <ProductLoading error={error} onRetry={() => mutate()} />;

  const capacity = [
    yacht.maxPersons && t('yacht.capacity.guests', { smart_count: yacht.maxPersons }),
    yacht.cabins && t('yacht.capacity.cabins', { smart_count: yacht.cabins }),
    yacht.berths && t('yacht.capacity.berths', { smart_count: yacht.berths }),
    yacht.wc && t('yacht.capacity.bathrooms', { smart_count: yacht.wc }),
  ].filter(Boolean);
  const equipment = (yacht.equipment ?? []).reduce<Record<string, { key: string | number; label?: string }[]>>((groups, item, index) => {
    const category = item.equipmentCategory?.name ?? t('app.yacht.equipment.other');
    groups[category] = [...(groups[category] ?? []), { key: item.id ?? index, label: item.name }];
    return groups;
  }, {});

  return (
    <ProductScreen product="YACHT" {...params} header={<Gallery images={yacht.images ?? []} />}>
      <View style={styles.intro}>
        <Heading>{yacht.name}</Heading>
        {yacht.departure && (
          <View style={styles.place}>
            <MapPin size={16} color={colors.muted} />
            <Text style={styles.muted}>{[yacht.departure.name, ...yacht.departure.ancestors].join(', ')}</Text>
          </View>
        )}
        {capacity.length > 0 && <Text style={styles.body}>{capacity.join(' · ')}</Text>}
      </View>
      {Object.keys(equipment).length > 0 && (
        <ProductSection title={t('yacht.equipment')}>
          {Object.entries(equipment).map(([category, items]) => (
            <ChipList key={category} title={category} items={items} />
          ))}
        </ProductSection>
      )}
      <ProductSection title={t('yacht.check.title')}>
        <FactList
          facts={[
            { label: t('yacht.check.in.time'), value: yacht.checkInTime && formatTime(yacht.checkInTime) },
            { label: t('yacht.check.out.time'), value: yacht.checkOutTime && formatTime(yacht.checkOutTime) },
            { label: t('yacht.check.in.days'), value: yacht.checkInDays?.map(day => t(`app.weekday.${day}`)).join(', ') },
            { label: t('yacht.check.out.days'), value: yacht.checkOutDays?.map(day => t(`app.weekday.${day}`)).join(', ') },
          ]}
        />
      </ProductSection>
      {yacht.departure && (
        <ProductSection title={t('yacht.location')}>
          <LocationMap name={yacht.departure.name} latitude={yacht.departure.latitude} longitude={yacht.departure.longitude} />
        </ProductSection>
      )}
      <ProductSection title={t('yacht.specifications')}>
        <FactList
          facts={[
            { label: t('yacht.spec.length'), value: yacht.model?.length },
            { label: t('yacht.spec.beam'), value: yacht.model?.beam },
            { label: t('yacht.spec.draught'), value: yacht.draught },
            { label: t('yacht.spec.sail'), value: yacht.sailType?.name },
            { label: t('yacht.spec.engine'), value: yacht.enginePower },
            { label: t('yacht.spec.fuel'), value: yacht.fuelTank },
            { label: t('yacht.spec.water'), value: yacht.waterTank },
          ]}
        />
      </ProductSection>
    </ProductScreen>
  );
}

const styles = StyleSheet.create({
  intro: { gap: space(2), paddingBottom: space(6) },
  place: { flexDirection: 'row', alignItems: 'center', gap: space(1.5) },
  muted: { fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
  body: { fontFamily: fonts.sans, fontSize: 16, lineHeight: 24, color: colors.body },
});
