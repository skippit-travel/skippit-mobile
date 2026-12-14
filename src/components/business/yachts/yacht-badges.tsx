import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, radius, space } from '@/styles/theme';

export type YachtBadge = { label: string; tone?: 'plain' | 'danger' };

const YachtBadges = ({ badges }: { badges: YachtBadge[] }) => (
  <View style={styles.badges}>
    {badges.map(badge => (
      <Text key={badge.label} style={[styles.badge, badge.tone === 'danger' && styles.danger]}>
        {badge.label}
      </Text>
    ))}
  </View>
);

export default YachtBadges;

const styles = StyleSheet.create({
  badges: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  badge: {
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.control,
    backgroundColor: colors.tintStrong,
    fontFamily: fonts.sansSemiBold,
    fontSize: 13,
    color: colors.ink,
  },
  danger: { backgroundColor: colors.dangerTint, color: colors.danger },
});
