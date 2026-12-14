import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import YachtCard from '@/components/business/yachts/yacht-card';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import RequestFailed from '@/components/general/request-failed';
import { Paragraph } from '@/components/general/typography';
import useCreateYacht from '@/hooks/use-create-yacht';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

const OwnerYachts = () => {
  const { t } = useI18n();
  const { data: yachts, error, mutate } = useSWR<Api.OwnerYachtTeaserResponse[], Error>(paths.ownerYachts);
  const { create, creating, errors } = useCreateYacht();
  return (
    <View style={styles.block}>
      <Text accessibilityRole="header" style={styles.title}>
        {t('app.yachts.title')}
      </Text>
      {!yachts && !error && <ActivityIndicator color={colors.primary} />}
      {!yachts && error && <RequestFailed onRetry={() => mutate()} />}
      {yachts?.length === 0 && <Paragraph>{t('app.yachts.empty')}</Paragraph>}
      {yachts?.map(yacht => (
        <YachtCard key={yacht.id} yacht={yacht} />
      ))}
      <Alert tone="error" messages={errors} />
      <Button label={t('yachts.create')} onPress={create} disabled={creating} />
      <Button variant="outline" label={t('app.yachts.import')} onPress={() => router.push('/business/connections')} />
      <Text accessibilityRole="header" style={[styles.title, styles.crew]}>
        {t('app.yachts.crew')}
      </Text>
    </View>
  );
};

export default OwnerYachts;

const styles = StyleSheet.create({
  block: { gap: space(4), paddingBottom: space(4) },
  title: { fontFamily: fonts.display, fontSize: 20, letterSpacing: -0.3, color: colors.ink },
  crew: { marginTop: space(4) },
});
