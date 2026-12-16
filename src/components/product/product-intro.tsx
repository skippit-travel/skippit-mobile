import { StyleSheet, Text, View } from 'react-native';
import { MapPin, type LucideIcon } from 'lucide-react-native';
import { Heading } from '@/components/general/typography';
import { colors, fonts, space } from '@/styles/theme';

type Props = {
  name: string;
  type?: string;
  place?: string;
  facts: { icon: LucideIcon; label?: string }[];
  description?: string;
};

const ProductIntro = ({ name, type, place, facts, description }: Props) => {
  const visible = facts.filter(fact => fact.label);
  return (
    <View style={styles.intro}>
      {type && <Text style={styles.type}>{type}</Text>}
      <Heading>{name}</Heading>
      {place && (
        <View style={styles.place}>
          <MapPin size={17} color={colors.marine} />
          <Text style={styles.location}>{place}</Text>
        </View>
      )}
      {visible.length > 0 && (
        <View style={styles.facts}>
          {visible.map(({ icon: Icon, label }) => (
            <View key={label} style={styles.fact}>
              <Icon size={22} strokeWidth={1.7} color={colors.marine} />
              <Text style={styles.label}>{label}</Text>
            </View>
          ))}
        </View>
      )}
      {description && <Text style={styles.description}>{description}</Text>}
    </View>
  );
};

export default ProductIntro;

const styles = StyleSheet.create({
  intro: { gap: space(1.5), paddingBottom: space(6) },
  type: { fontFamily: fonts.sansBold, fontSize: 12, color: colors.marine, textTransform: 'uppercase', letterSpacing: 1.5 },
  place: { flexDirection: 'row', alignItems: 'center', gap: space(1) },
  location: { flex: 1, fontFamily: fonts.sans, fontSize: 16, color: colors.muted },
  facts: { flexDirection: 'row', flexWrap: 'wrap', justifyContent: 'space-between', gap: space(2), marginTop: space(4) },
  fact: { flexShrink: 1, gap: space(1.5) },
  label: { fontFamily: fonts.sansBold, fontSize: 14, color: colors.ink },
  description: { marginTop: space(3), fontFamily: fonts.sans, fontSize: 16, lineHeight: 26, color: colors.body },
});
