import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { ChevronRight, Ship } from 'lucide-react-native';
import YachtBadges from '@/components/business/yachts/yacht-badges';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

const YachtCard = ({ yacht }: { yacht: Api.OwnerYachtTeaserResponse }) => {
  const { t } = useI18n();
  const name = yacht.name || t('yachts.unnamed');
  const photo = yacht.photo?.small ?? yacht.photo?.original;
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={name}
      onPress={() => router.push({ pathname: '/business/yachts/[id]', params: { id: String(yacht.id) } })}
      style={({ pressed }) => [styles.card, pressed && styles.pressed]}
    >
      {photo ? (
        <Image source={{ uri: photo }} style={styles.photo} />
      ) : (
        <View style={[styles.photo, styles.empty]}>
          <Ship size={24} color={colors.muted} />
        </View>
      )}
      <View style={styles.main}>
        <Text numberOfLines={1} style={styles.name}>
          {name}
        </Text>
        <YachtBadges
          badges={[
            { label: t(`yachts.status.${yacht.status}`) },
            ...(yacht.review ? [{ label: t(`yachts.review.${yacht.review}`) }] : []),
            ...(yacht.paused ? [{ label: t(`yachts.paused.${yacht.paused}`), tone: 'danger' as const }] : []),
          ]}
        />
      </View>
      <ChevronRight size={20} color={colors.muted} />
    </Pressable>
  );
};

export default YachtCard;

const styles = StyleSheet.create({
  card: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(4),
    padding: space(4),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.panel,
  },
  pressed: { backgroundColor: colors.tint },
  photo: { width: 64, height: 64, borderRadius: radius.control, backgroundColor: colors.tint },
  empty: { alignItems: 'center', justifyContent: 'center' },
  main: { flex: 1, gap: space(2) },
  name: { fontFamily: fonts.display, fontSize: 18, color: colors.ink },
});
