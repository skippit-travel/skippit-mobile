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
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatTime } from '@/utils/date';
import type YachtDef from '@/utils/shapes/yacht-def';

type PricedOption = NonNullable<YachtDef['extraServices']>[number];

const dayName = (day: string) => day.charAt(0) + day.slice(1).toLowerCase();

const PricedOptions = ({ items }: { items: PricedOption[] }) => (
  <View style={styles.options}>
    {items.map((item, index) => (
      <View key={item.id} style={[styles.option, index > 0 && styles.optionDivided]}>
        <Text style={styles.optionLabel}>{item.label}</Text>
        <Text style={styles.optionPrice}>{`€ ${item.amount} ${item.priceMeasure}`}</Text>
      </View>
    ))}
  </View>
);

export default function YachtProfileScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<TripParams>();
  const { data: yacht, error } = useSWR<YachtDef, Error>([paths.productYacht(params.id), { from: params.from, to: params.to }], {
    keepPreviousData: true,
  });
  if (!yacht) return <ProductLoading error={error} />;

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
        {yacht.location && (
          <View style={styles.place}>
            <MapPin size={16} color={colors.muted} />
            <Text style={styles.muted}>{yacht.location.name}</Text>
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
      {!!yacht.extraServices?.length && (
        <ProductSection title={t('yacht.extra.services')}>
          <PricedOptions items={yacht.extraServices} />
        </ProductSection>
      )}
      {!!yacht.extraEquipment?.length && (
        <ProductSection title={t('yacht.extra.options')}>
          <PricedOptions items={yacht.extraEquipment} />
        </ProductSection>
      )}
      <ProductSection title={t('yacht.check.title')}>
        <FactList
          facts={[
            { label: t('yacht.check.in.time'), value: yacht.checkInTime && formatTime(yacht.checkInTime) },
            { label: t('yacht.check.out.time'), value: yacht.checkOutTime && formatTime(yacht.checkOutTime) },
            { label: t('yacht.check.in.days'), value: yacht.checkInDays?.map(dayName).join(', ') },
            { label: t('yacht.check.out.days'), value: yacht.checkOutDays?.map(dayName).join(', ') },
          ]}
        />
      </ProductSection>
      {yacht.location && (
        <ProductSection title={t('yacht.location')}>
          <LocationMap name={yacht.location.name} latitude={yacht.location.latitude} longitude={yacht.location.longitude} />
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
  options: { borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel },
  option: { flexDirection: 'row', justifyContent: 'space-between', gap: space(4), paddingHorizontal: space(4), paddingVertical: space(3) },
  optionDivided: { borderTopWidth: 1, borderTopColor: colors.line },
  optionLabel: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  optionPrice: { fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
});
