import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatDate } from '@/utils/date';

const DepartureDate = ({ date }: { date: string }) => (
  <View style={styles.box}>
    <Text style={styles.month}>{formatDate(date, { month: 'short' })}</Text>
    <Text style={styles.day}>{formatDate(date, { day: 'numeric' })}</Text>
  </View>
);

export default DepartureDate;

const styles = StyleSheet.create({
  box: {
    alignSelf: 'flex-start',
    minWidth: 52,
    minHeight: 54,
    paddingHorizontal: space(1),
    borderRadius: radius.panel,
    borderWidth: 1,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  month: { color: colors.primary, fontFamily: fonts.sansBold, fontSize: 11, letterSpacing: 1, textTransform: 'uppercase' },
  day: { color: colors.ink, fontFamily: fonts.display, fontSize: 20 },
});
