import { StyleSheet, Text, View } from 'react-native';
import Svg, { Circle, Path } from 'react-native-svg';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';

const YachtDimensions = ({ length }: { length: number }) => {
  const { t } = useI18n();
  return (
    <View style={styles.frame}>
      <Svg viewBox="0 0 320 125" width="100%" height={125} stroke={colors.marine} strokeLinejoin="round" strokeLinecap="round" fill="none">
        <Circle cx="227" cy="43" r="22" fill={colors.tintStrong} stroke="none" />
        <Path d="M0 94L30 83Q37 81 42 83L74 96L111 95L240 94L288 80Q294 78 300 81L320 90V101H0Z" fill={colors.tintStrong} stroke="none" />
        <Path d="M0 101H320M19 109H70M86 109H177M204 109H225M249 109H285M54 116H128M165 116H246" opacity={0.45} />
        <Path d="M50 46q7 0 10 5q3 -5 10 -5M82 34q5 0 7 3q2 -3 7 -3" />
        <Path d="M155 8V90M155 10L225 88M155 11L87 90" />
        <Path d="M151 15Q111 46 99 78L151 77ZM160 21Q180 56 162 78L213 81Z" fill={colors.white} />
        <Path d="M152 80H96M105 88H127L133 83H172L186 88H212M92 90V83H104V89M213 89V84H229L226 88" />
        <Path d="M80 89Q163 94 236 87L216 101H93Z" fill={colors.marine} />
        <Path d="M95 95H160M175 95H182M191 95H198" stroke={colors.white} />
      </Svg>
      <View style={styles.dimension}>
        <View style={styles.line} />
        <Text style={styles.label}>
          {t('yacht.spec.length')} · {t('app.product.metres', { value: length })}
        </Text>
        <View style={styles.line} />
      </View>
    </View>
  );
};

export default YachtDimensions;

const styles = StyleSheet.create({
  frame: { backgroundColor: colors.mist, borderRadius: radius.panel, paddingVertical: space(3), overflow: 'hidden' },
  dimension: { flexDirection: 'row', alignItems: 'center', gap: space(3), marginHorizontal: space(4), marginTop: space(1) },
  line: { flex: 1, height: 1, backgroundColor: colors.marine, opacity: 0.4 },
  label: { fontFamily: fonts.sansBold, fontSize: 15, color: colors.marine },
});
