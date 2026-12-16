import { Image, Pressable, StyleSheet, Text, useWindowDimensions, View } from 'react-native';
import { ArrowRight, CircleUser, MapPin, Sailboat, ShipWheel } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatCurrency } from '@/utils/money';
import type OfferDef from '@/utils/shapes/offer-def';
import type { Product } from '@/utils/search';
import type * as Api from '@/utils/shapes/api-types';

type Props = {
  product: Product;
  photo?: string;
  name: string;
  details: string;
  departures?: string;
  offer: OfferDef | null;
  priceBasis: Api.PriceBasis;
  stay?: { nights: number; offer: OfferDef | null };
  onPress: () => void;
};

const ResultCard = ({ product, photo, name, details, departures, offer, priceBasis, stay, onPress }: Props) => {
  const { t } = useI18n();
  const { width, height } = useWindowDimensions();
  const skipper = product === 'SKIPPER';
  const photoHeight = Math.min((width - space(10)) / (skipper ? 1.06 : 1.65), height * 0.39);
  const Placeholder = skipper ? CircleUser : Sailboat;
  const basis = t(`public.search.tile.basis.${priceBasis}`);
  const from = priceBasis !== 'TRIP' && t('public.search.tile.from');
  const price = offer && formatCurrency(offer.total);
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={name}
      accessibilityHint={[details, departures, from, price, price && basis].filter(Boolean).join(', ')}
      onPress={onPress}
      style={({ pressed }) => [styles.card, pressed && styles.pressed]}
    >
      <View style={[styles.photo, { height: photoHeight }]}>
        <Placeholder size={58} color={colors.marine} strokeWidth={1.2} />
        {photo && <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} resizeMode="cover" />}
      </View>
      <View style={styles.info}>
        <View style={styles.row}>
          <Text numberOfLines={2} style={styles.name}>
            {name}
          </Text>
          <ArrowRight size={20} color={colors.ink} />
        </View>
        {!!details && (
          <View style={styles.row}>
            {skipper && <ShipWheel size={16} color={colors.marine} />}
            <Text style={styles.details}>{details}</Text>
          </View>
        )}
        {!!departures && (
          <View style={styles.row}>
            <MapPin size={16} color={colors.marine} />
            <Text numberOfLines={2} style={styles.details}>
              {departures}
            </Text>
          </View>
        )}
      </View>
      {price && (
        <View style={[styles.offer, skipper && styles.divider]}>
          <View style={styles.price}>
            {from && <Text style={styles.details}>{from}</Text>}
            <Text style={styles.total}>{price}</Text>
            <Text style={styles.details}>{basis}</Text>
          </View>
          {stay?.offer && (
            <Text style={styles.details}>
              {t('public.search.tile.stay', { smart_count: stay.nights, total: formatCurrency(stay.offer.total) })}
            </Text>
          )}
        </View>
      )}
    </Pressable>
  );
};

export default ResultCard;

const styles = StyleSheet.create({
  card: { gap: space(2.5) },
  pressed: { opacity: 0.85 },
  photo: {
    width: '100%',
    overflow: 'hidden',
    borderRadius: radius.panel,
    backgroundColor: colors.tint,
    alignItems: 'center',
    justifyContent: 'center',
  },
  info: { gap: space(1) },
  row: { flexDirection: 'row', alignItems: 'center', gap: space(1.5) },
  name: { flex: 1, fontFamily: fonts.display, fontSize: 20, letterSpacing: -0.4, color: colors.ink },
  details: { flexShrink: 1, fontFamily: fonts.sans, fontSize: 15, lineHeight: 21, color: colors.muted },
  offer: { gap: space(1) },
  divider: { borderTopWidth: 1, borderTopColor: colors.line, paddingTop: space(2.5) },
  price: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'baseline', gap: space(1) },
  total: { fontFamily: fonts.sansBold, fontSize: 18, color: colors.ink },
});
