import { StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import { TextLink } from '@/components/general/typography';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

type Props = { companion: Api.CompanionBookingResponse; isClient: boolean };

const CompanionBooking = ({ companion, isClient }: Props) => {
  const { t } = useI18n();
  const name = `${t(`ProductSummary.${'user' in companion.product ? 'skipper' : 'yacht'}`)}: ${companion.product.name}`;
  return (
    <ProductSection title={t('CompanionBooking.title')}>
      <View style={styles.row}>
        {isClient ? (
          <TextLink onPress={() => router.push({ pathname: '/trips/[id]', params: { id: String(companion.id) } })}>{name}</TextLink>
        ) : (
          <Text style={styles.name}>{name}</Text>
        )}
        <Text style={styles.status}>{`#${companion.id} · ${t(companion.bookStatus)}`}</Text>
      </View>
      {companion.endsWithThisBooking && <Text style={styles.note}>{t('CompanionBooking.endsTogether')}</Text>}
    </ProductSection>
  );
};

export default CompanionBooking;

const styles = StyleSheet.create({
  row: { gap: space(1) },
  name: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  status: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  note: { fontFamily: fonts.sans, fontSize: 14, lineHeight: 20, color: colors.muted },
});
