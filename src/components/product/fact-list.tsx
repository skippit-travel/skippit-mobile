import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, space } from '@/styles/theme';

type Props = { facts: { label: string; value?: string | number | null }[] };

const FactList = ({ facts }: Props) => (
  <View style={styles.list}>
    {facts
      .filter(fact => fact.value)
      .map(fact => (
        <View key={fact.label} style={styles.fact}>
          <Text style={styles.label}>{fact.label}</Text>
          <Text style={styles.value}>{fact.value}</Text>
        </View>
      ))}
  </View>
);

export default FactList;

const styles = StyleSheet.create({
  list: { flexDirection: 'row', flexWrap: 'wrap', rowGap: space(4) },
  fact: { width: '50%', gap: space(0.5), paddingRight: space(4) },
  label: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  value: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
});
