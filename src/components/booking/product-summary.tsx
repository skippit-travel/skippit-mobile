import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { CircleUser, Sailboat } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type { BookingProductDef } from '@/utils/shapes/booking-def';

export const productThumbnail = (product: BookingProductDef) =>
  product.type === 'SKIPPER' ? product.user?.photo?.thumbnail : product.image?.thumbnail;

type Props = {
  product: BookingProductDef;
  query: { from: string; to: string; guests?: string; departure?: string };
  disabled?: boolean;
  onOpen?: () => void;
};

const ProductSummary = ({ product, query, disabled, onOpen }: Props) => {
  const { t } = useI18n();
  const skipper = product.type === 'SKIPPER';
  const photo = productThumbnail(product);
  const Placeholder = skipper ? CircleUser : Sailboat;
  const role = !skipper
    ? t('ProductSummary.yacht')
    : product.completedTrips === undefined
      ? t('ProductSummary.skipper')
      : [
          t('ProductSummary.skipper'),
          product.completedTrips
            ? t('BusinessProfileTeaser.completedTrips', { smart_count: product.completedTrips })
            : t('BusinessProfileTeaser.newMember'),
        ].join(' · ');
  const params = { id: String(product.id), ...query };
  return (
    <Pressable
      accessibilityRole="link"
      accessibilityLabel={product.name}
      disabled={disabled}
      onPress={() => {
        onOpen?.();
        router.push(skipper ? { pathname: '/profiles/[id]', params } : { pathname: '/yachts/[id]', params });
      }}
      style={({ pressed }) => [styles.summary, pressed && styles.pressed]}
    >
      <View style={styles.photo}>
        {photo ? <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} /> : <Placeholder size={28} color={colors.muted} />}
      </View>
      <View style={styles.text}>
        <Text numberOfLines={2} style={styles.name}>
          {product.name}
        </Text>
        <Text style={styles.role}>{role}</Text>
      </View>
    </Pressable>
  );
};

export default ProductSummary;

const styles = StyleSheet.create({
  summary: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  pressed: { opacity: 0.85 },
  photo: {
    width: 64,
    height: 64,
    overflow: 'hidden',
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.control,
    backgroundColor: colors.tint,
  },
  text: { flex: 1, gap: space(0.5) },
  name: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  role: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
