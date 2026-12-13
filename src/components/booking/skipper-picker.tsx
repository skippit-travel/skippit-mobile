import type { ReactNode } from 'react';
import { ActivityIndicator, Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { CircleUser } from 'lucide-react-native';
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

const SkipperPicker = ({ departure, skippers, selected, disabled, onSelect }: Props) => {
  const { t } = useI18n();
  const { items, error, retry, loadMore, loadingMore, hasMore } = skippers;
  const rows = items && selected && !items.some(skipper => skipper.id === selected.id) ? [selected, ...items] : items;
  return (
    <ProductSection title={t('SkipperPicker.title')}>
      {!items && !error && <ActivityIndicator color={colors.primary} />}
      {error && !items && <TextLink onPress={retry}>{t('app.retry')}</TextLink>}
      {items && (
        <Text style={styles.description}>
          {t(items.length ? 'SkipperPicker.description' : 'SkipperPicker.none', { marina: departure.name })}
        </Text>
      )}
      {!!items?.length && (
        <View style={styles.list}>
          <Choice label={t('SkipperPicker.without')} checked={!selected} disabled={disabled} onPress={() => onSelect(undefined)}>
            <Text style={styles.name}>{t('SkipperPicker.without')}</Text>
          </Choice>
          {rows?.map(skipper => {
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
          {error && <TextLink onPress={retry}>{t('app.retry')}</TextLink>}
          {hasMore && !loadingMore && !error && <TextLink onPress={loadMore}>{t('SkipperPicker.more')}</TextLink>}
        </View>
      )}
    </ProductSection>
  );
};

export default SkipperPicker;

const styles = StyleSheet.create({
  description: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.muted },
  list: { gap: space(3) },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    padding: space(4),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
  },
  rowChecked: { borderColor: colors.ink },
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
  name: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 13, color: colors.muted },
  price: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.ink },
});
