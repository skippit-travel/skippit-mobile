import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { Check, Minus, Plus } from 'lucide-react-native';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import type YachtDef from '@/utils/shapes/yacht-def';

const Group = ({ category, items, initial }: { category: string; items: string[]; initial: boolean }) => {
  const [expanded, setExpanded] = useState(initial);
  const Icon = expanded ? Minus : Plus;
  return (
    <View style={styles.group}>
      <Pressable
        accessibilityLabel={category}
        accessibilityRole="button"
        accessibilityState={{ expanded }}
        onPress={() => setExpanded(!expanded)}
        style={styles.toggle}
      >
        <Text style={styles.category}>{category}</Text>
        <Icon size={18} color={colors.ink} />
      </Pressable>
      {expanded && (
        <View style={styles.items}>
          {items.map(item => (
            <View style={styles.item} key={item}>
              <Check color={colors.marine} size={18} />
              <Text style={styles.text}>{item}</Text>
            </View>
          ))}
        </View>
      )}
    </View>
  );
};

const YachtEquipment = ({ equipment }: { equipment: YachtDef['equipment'] }) => {
  const { t } = useI18n();
  const groups = new Map<string, string[]>();
  for (const item of equipment ?? []) {
    if (!item.name) continue;
    const category = item.equipmentCategory?.name ?? t('app.yacht.equipment.other');
    const names = groups.get(category) ?? [];
    if (!names.includes(item.name)) names.push(item.name);
    groups.set(category, names);
  }
  if (!groups.size) return null;
  return (
    <ProductSection title={t('yacht.equipment')}>
      <View>
        {Array.from(groups, ([category, items], index) => (
          <Group key={category} category={category} items={items} initial={index === 0} />
        ))}
      </View>
    </ProductSection>
  );
};

export default YachtEquipment;

const styles = StyleSheet.create({
  group: { borderTopWidth: 1, borderTopColor: colors.line },
  toggle: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingVertical: space(4) },
  category: { flex: 1, fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  items: { flexDirection: 'row', flexWrap: 'wrap', rowGap: space(4), paddingBottom: space(4) },
  item: { flexDirection: 'row', width: '50%', gap: space(2), paddingRight: space(2) },
  text: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.body },
});
