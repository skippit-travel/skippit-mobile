import { StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { Bath, BedDouble, CalendarCheck, Clock, Moon, ShipWheel, Users } from 'lucide-react-native';
import Alert from '@/components/general/alert';
import { Paragraph } from '@/components/general/typography';
import FactList from '@/components/product/fact-list';
import Gallery from '@/components/product/gallery';
import LocationMap from '@/components/product/location-map';
import ProductIntro from '@/components/product/product-intro';
import ProductScreen, { ProductLoading, type TripParams } from '@/components/product/product-screen';
import ProductSection from '@/components/product/product-section';
import YachtDimensions from '@/components/product/yacht-dimensions';
import YachtEquipment from '@/components/product/yacht-equipment';
import useYachtTrip from '@/hooks/use-yacht-trip';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatTime } from '@/utils/date';
import { placeLabel } from '@/utils/place';

export default function YachtProfile({ preview = false }: { preview?: boolean }) {
  const { t } = useI18n();
  const params = useLocalSearchParams<TripParams>();
  const { yacht, error, reload, points, point, schedule, availability } = useYachtTrip(params, preview);
  if (preview && yacht && !point) return <Paragraph style={styles.empty}>{t('yachts.previewNoDeparture')}</Paragraph>;
  if (!yacht || !point) return <ProductLoading error={error} onRetry={reload} />;

  const measure = (value: number | undefined, unit: string) => (value ? t(`app.product.${unit}`, { value }) : undefined);
  const capacity = (value: number | undefined, key: string) => (value ? t(key, { smart_count: value }) : undefined);
  const specs = [
    { label: t('yacht.spec.beam'), value: measure(yacht.model?.beam, 'metres') },
    { label: t('yacht.spec.draught'), value: measure(yacht.draught, 'metres') },
    { label: t('yacht.spec.engine'), value: measure(yacht.enginePower, 'power') },
    { label: t('yacht.spec.fuel'), value: measure(yacht.fuelTank, 'litres') },
    { label: t('yacht.spec.water'), value: measure(yacht.waterTank, 'litres') },
    { label: t('yacht.spec.sail'), value: yacht.sailType?.name },
    { label: t('yachts.field.steeringType'), value: yacht.steeringType?.name },
    { label: t('yachts.field.model'), value: yacht.model?.name },
  ].filter(spec => spec.value);
  const times = [
    { icon: CalendarCheck, label: t('yacht.check.in.time'), time: schedule?.checkInTime },
    { icon: Clock, label: t('yacht.check.out.time'), time: schedule?.checkOutTime },
  ];
  const weekdays = (days?: string[]) =>
    days?.length === 7 ? t('app.product.everyDay') : days?.map(day => t(`app.weekday.${day}`)).join(', ');
  const terms = [
    { label: t('yacht.check.in.days'), value: weekdays(schedule?.checkInDays) },
    { label: t('yacht.check.out.days'), value: weekdays(schedule?.checkOutDays) },
    {
      label: t('yacht.check.return'),
      value: schedule?.returnPoint && schedule.returnPoint.ref !== point.ref ? placeLabel(schedule.returnPoint) : undefined,
    },
    { label: t('yacht.check.min-nights'), value: schedule?.minNights },
    { label: t('yacht.check.weekly'), value: schedule?.weeklyRates ? t('yacht.check.weekly.yes') : undefined },
  ];

  return (
    <ProductScreen
      product="YACHT"
      {...params}
      availability={availability}
      points={points}
      point={point}
      header={yacht.images?.length ? <Gallery images={yacht.images} /> : null}
    >
      {preview && (
        <View style={styles.note}>
          <Alert tone="success" messages={[t('yachts.previewNote')]} />
        </View>
      )}
      <ProductIntro
        name={yacht.name}
        type={[yacht.category?.name, t(`yacht.charter.${yacht.charterType}`)].filter(Boolean).join(' / ')}
        place={[point.name, ...point.ancestors].join(', ')}
        facts={[
          { icon: Users, label: capacity(yacht.maxPersons, 'yacht.capacity.guests') },
          { icon: BedDouble, label: capacity(yacht.cabins, 'yacht.capacity.cabins') },
          { icon: Moon, label: capacity(yacht.berths, 'yacht.capacity.berths') },
          { icon: Bath, label: capacity(yacht.wc, 'app.product.baths') },
        ]}
        description={yacht.description}
      />
      {yacht.charterType === 'BAREBOAT' && (
        <View style={styles.callout}>
          <ShipWheel size={28} color={colors.marine} />
          <View style={styles.copy}>
            <Text style={styles.value}>{t('app.product.skipper')}</Text>
            <Text style={styles.label}>{t('app.product.skipperHelp')}</Text>
          </View>
        </View>
      )}
      {(!!yacht.model?.length || specs.length > 0) && (
        <ProductSection title={t('app.product.space')}>
          {!!yacht.model?.length && <YachtDimensions length={yacht.model.length} />}
          <View style={styles.specs}>
            {specs.map(({ label, value }) => (
              <View key={label} style={styles.spec}>
                <Text style={styles.label}>{label}</Text>
                <Text style={styles.value}>{value}</Text>
              </View>
            ))}
          </View>
        </ProductSection>
      )}
      <YachtEquipment equipment={yacht.equipment} />
      <ProductSection title={t('app.product.schedule')}>
        <View style={styles.schedule}>
          <LocationMap key={point.ref} name={point.name} latitude={point.latitude} longitude={point.longitude} />
          {times.map(
            ({ icon: Icon, label, time }) =>
              time && (
                <View key={label} style={styles.time}>
                  <Icon size={19} color={colors.marine} />
                  <Text style={styles.label}>{label}</Text>
                  <Text style={styles.value}>{formatTime(time)}</Text>
                </View>
              )
          )}
        </View>
        <FactList facts={terms} />
      </ProductSection>
    </ProductScreen>
  );
}

const styles = StyleSheet.create({
  empty: { padding: space(5) },
  note: { paddingBottom: space(4) },
  callout: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: colors.mist,
    borderRadius: radius.panel,
    gap: space(3),
    padding: space(4),
    marginBottom: space(6),
  },
  copy: { flex: 1, gap: space(1) },
  specs: { flexDirection: 'row', flexWrap: 'wrap', rowGap: space(4) },
  spec: { width: '33.33%', gap: space(0.5), paddingRight: space(2) },
  label: { fontFamily: fonts.sans, fontSize: 14, lineHeight: 20, color: colors.muted },
  value: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  schedule: { backgroundColor: colors.mist, borderRadius: radius.panel, overflow: 'hidden' },
  time: {
    flexDirection: 'row',
    gap: space(2),
    alignItems: 'center',
    paddingVertical: space(3),
    marginHorizontal: space(4),
    borderTopWidth: 1,
    borderColor: colors.line,
  },
});
