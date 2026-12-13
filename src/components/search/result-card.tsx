import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { CircleUser, Sailboat } from 'lucide-react-native';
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
  details?: string;
  offer?: OfferDef | null;
  priceBasis?: Api.PriceBasis;
  stay?: { nights: number; offer: OfferDef | null };
  onPress: () => void;
};

const ResultCard = ({ product, photo, name, details, offer, priceBasis = 'TRIP', stay, onPress }: Props) => {
  const { t } = useI18n();
  const Placeholder = product === 'SKIPPER' ? CircleUser : Sailboat;
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={name}
      onPress={onPress}
      style={({ pressed }) => [styles.card, pressed && styles.pressed]}
    >
      <View style={styles.photo}>
        {photo ? (
          <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} resizeMode="cover" />
        ) : (
          <Placeholder size={48} color={colors.muted} strokeWidth={1.25} />
        )}
      </View>
      <View style={styles.text}>
        <View style={styles.main}>
          <Text numberOfLines={1} style={styles.name}>
            {name}
          </Text>
          {details && <Text style={styles.details}>{details}</Text>}
        </View>
        {offer && (
          <View style={styles.offer}>
            {priceBasis !== 'TRIP' && <Text style={styles.details}>{t('public.search.tile.from')}</Text>}
            <Text style={styles.total}>{formatCurrency(offer.total)}</Text>
            <Text style={styles.details}>{t(`public.search.tile.basis.${priceBasis}`)}</Text>
            {stay?.offer && (
              <Text style={styles.details}>
                {t('public.search.tile.stay', { smart_count: stay.nights, total: formatCurrency(stay.offer.total) })}
              </Text>
            )}
          </View>
        )}
      </View>
    </Pressable>
  );
};

export default ResultCard;

const styles = StyleSheet.create({
  card: { gap: space(3) },
  pressed: { opacity: 0.85 },
  photo: {
    aspectRatio: 4 / 3,
    overflow: 'hidden',
    borderRadius: radius.panel,
    backgroundColor: colors.tint,
    alignItems: 'center',
    justifyContent: 'center',
  },
  text: { flexDirection: 'row', alignItems: 'flex-start', justifyContent: 'space-between', gap: space(4) },
  main: { flex: 1, gap: space(1) },
  name: { fontFamily: fonts.display, fontSize: 19, letterSpacing: -0.3, color: colors.ink },
  details: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  offer: { alignItems: 'flex-end' },
  total: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.ink },
});
