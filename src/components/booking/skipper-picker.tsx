import type { ReactNode } from 'react';
import { ActivityIndicator, Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { CircleUser, ShipWheel } from 'lucide-react-native';
import { paths } from '@/actions/paths';
import { TextLink } from '@/components/general/typography';
import ProductSection from '@/components/product/product-section';
import useSearchResults from '@/hooks/use-search-results';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatCurrency, offerInEuros } from '@/utils/money';
import type PlaceDef from '@/utils/shapes/place-def';
import type { SkipperTeaserDef } from '@/utils/shapes/skipper-def';

export const useEligibleSkippers = (yachtId?: string, departure?: PlaceDef, from?: string, to?: string, guests?: string) =>
  useSearchResults<SkipperTeaserDef>(yachtId && departure && from && to && guests ? paths.productYachtSkippers(yachtId) : null, {
    departure: departure?.ref,
    from,
    to,
    guests,
    size: 5,
  });

type Props = {
  departure: PlaceDef;
  from: string;
  to: string;
  guests: string;
  skippers: ReturnType<typeof useEligibleSkippers>;
  selected?: SkipperTeaserDef;
  disabled?: boolean;
  onSelect: (skipper?: SkipperTeaserDef) => void;
};

const Choice = ({
  label,
  checked,
  disabled,
  onPress,
  children,
}: {
  label: string;
  checked: boolean;
  disabled?: boolean;
  onPress: () => void;
  children: ReactNode;
}) => (
  <Pressable
    accessibilityRole="radio"
    accessibilityLabel={label}
    accessibilityState={{ checked, disabled }}
    disabled={disabled}
    onPress={onPress}
    style={[styles.row, checked && styles.rowChecked]}
  >
    <View style={[styles.radio, checked && styles.radioChecked]}>{checked && <View style={styles.radioDot} />}</View>
    {children}
  </Pressable>
);

const SkipperPicker = ({ departure, from, to, guests, skippers, selected, disabled, onSelect }: Props) => {
  const { t } = useI18n();
  const { items, error, retry, loadMore, loadingMore, hasMore } = skippers;
  const rows = selected && !items?.some(skipper => skipper.id === selected.id) ? [selected, ...(items ?? [])] : items;
  return (
    <ProductSection title={t('SkipperPicker.title')}>
      {!items && !error && <ActivityIndicator color={colors.primary} />}
      {items && !error && (
        <Text style={styles.description}>
          {t(items.length ? 'SkipperPicker.description' : 'SkipperPicker.none', { marina: departure.name })}
        </Text>
      )}
      {!!rows?.length && (
        <View style={styles.list}>
          <Choice label={t('SkipperPicker.without')} checked={!selected} disabled={disabled} onPress={() => onSelect(undefined)}>
            <Text style={[styles.name, styles.main]}>{t('SkipperPicker.without')}</Text>
            <Text style={styles.details}>{formatCurrency(0)}</Text>
          </Choice>
          {rows.map(skipper => {
            const offer = offerInEuros((selected?.id === skipper.id ? selected : skipper).offer);
            return (
              <Choice
                key={skipper.id}
                label={skipper.name}
                checked={selected?.id === skipper.id}
                disabled={disabled}
                onPress={() => onSelect(skipper)}
              >
                <View style={styles.photo}>
                  {skipper.user?.photo?.thumbnail ? (
                    <Image source={{ uri: skipper.user.photo.thumbnail }} style={StyleSheet.absoluteFill} />
                  ) : (
                    <CircleUser size={24} color={colors.muted} />
                  )}
                </View>
                <View style={styles.main}>
                  <Text numberOfLines={1} style={styles.name}>
                    {skipper.name}
                  </Text>
                  <Text style={styles.details}>
                    {skipper.completedTrips
                      ? t('BusinessProfileTeaser.completedTrips', { smart_count: skipper.completedTrips })
                      : t('BusinessProfileTeaser.newMember')}
                  </Text>
                </View>
                {offer && <Text style={styles.price}>{formatCurrency(offer.total)}</Text>}
              </Choice>
            );
          })}
          {loadingMore && <ActivityIndicator color={colors.primary} />}
          {selected && (
            <TextLink
              disabled={disabled}
              onPress={() =>
                router.push({ pathname: '/profiles/[id]', params: { id: String(selected.id), from, to, guests, departure: departure.ref } })
              }
            >
              {t('app.book.meet', { name: selected.name })}
            </TextLink>
          )}
          {hasMore && !loadingMore && !error && <TextLink onPress={loadMore}>{t('SkipperPicker.more')}</TextLink>}
        </View>
      )}
      {error && (
        <View style={styles.error}>
          <ShipWheel size={22} color={colors.marine} />
          <View style={styles.main}>
            <Text style={styles.description}>{t('app.book.skippers.failed')}</Text>
            <TextLink onPress={retry}>{t('app.retry')}</TextLink>
          </View>
        </View>
      )}
    </ProductSection>
  );
};

export default SkipperPicker;

const styles = StyleSheet.create({
  description: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.muted },
  list: { gap: space(2) },
  error: { flexDirection: 'row', gap: space(3), backgroundColor: colors.mist, padding: space(4), borderRadius: radius.panel },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    padding: space(3),
    minHeight: 50,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
  },
  rowChecked: { borderColor: colors.ink, backgroundColor: colors.mist },
  radio: {
    width: 22,
    height: 22,
    borderRadius: 11,
    borderWidth: 1.5,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  radioChecked: { borderColor: colors.ink },
  radioDot: { width: 12, height: 12, borderRadius: 6, backgroundColor: colors.ink },
  photo: {
    width: 44,
    height: 44,
    overflow: 'hidden',
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: 22,
    backgroundColor: colors.tint,
  },
  main: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 13, color: colors.muted },
  price: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
});
