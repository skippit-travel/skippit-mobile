import { useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import { refreshYachts } from '@/actions/refresh';
import OwnerReviewPanel from '@/components/business/yachts/owner-review-panel';
import YachtBadges from '@/components/business/yachts/yacht-badges';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import RequestFailed from '@/components/general/request-failed';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

const RIGHTS = ['canImport', 'canSync', 'canBook', 'presentation', 'calendar'] as const;

const RequestForm = ({ providers, onSent }: { providers: Api.OwnerProviderResponse[]; onSent: () => Promise<unknown> }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const [provider, setProvider] = useState(providers.length ? [0] : []);
  const [account, setAccount] = useState('');
  const [note, setNote] = useState('');
  const chosen = providers[provider[0]]?.provider;

  async function onSend() {
    const sent = await run(async () => {
      await api.post(paths.ownerConnections, { provider: chosen, account: account.trim(), note: note.trim() || undefined });
      await onSent();
    });
    if (!sent) return;
    setAccount('');
    setNote('');
  }

  return (
    <View style={authStyles.form}>
      <SelectField
        label={t('yachts.connections.provider')}
        options={providers.map((item, index) => ({ value: index, label: item.provider }))}
        value={provider}
        onChange={setProvider}
      />
      <TextField label={t('yachts.connections.account')} value={account} onChangeText={setAccount} autoCapitalize="words" maxLength={200} />
      <TextField
        multiline
        label={t('yachts.connections.note')}
        value={note}
        onChangeText={setNote}
        autoCapitalize="sentences"
        maxLength={1000}
      />
      <Alert tone="error" messages={errors} />
      <Button label={t('yachts.connections.send')} onPress={onSend} disabled={saving || !chosen || !account.trim()} />
    </View>
  );
};

const GrantCard = ({ grant, onChanged }: { grant: Api.OwnerGrantResponse; onChanged: () => Promise<unknown> }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const id = String(grant.id);
  const title = `${grant.provider} · ${grant.account}`;
  const act = (path: string) =>
    run(async () => {
      await api.post(path);
      await Promise.all([onChanged(), refreshYachts()]);
    });
  return (
    <View accessibilityLabel={title} style={styles.card}>
      <Text accessibilityRole="header" style={styles.cardTitle}>
        {title}
      </Text>
      <YachtBadges badges={[{ label: t(`yachts.grant.${grant.state}`) }, ...(grant.usable ? [{ label: t('yachts.grant.usable') }] : [])]} />
      {grant.state === 'GRANTED' && (
        <Paragraph>
          {t('yachts.grant.scope', {
            smart_count: grant.vessels,
            rights: RIGHTS.filter(right => grant[right])
              .map(right => t(`yachts.grant.right.${right}`))
              .join(', '),
          })}
        </Paragraph>
      )}
      <Alert tone="error" messages={[...(grant.reason ? [grant.reason] : []), ...errors]} />
      {grant.state === 'GRANTED' && !grant.consentedAt && (
        <Button label={t('yachts.grant.consent')} onPress={() => act(paths.ownerConnectionConsent(id))} disabled={saving} />
      )}
      {grant.usable && (
        <Button
          variant="outline"
          label={t('yachts.grant.preview')}
          onPress={() => router.push({ pathname: '/business/connections/[id]', params: { id } })}
        />
      )}
      {(grant.state === 'REQUESTED' || grant.state === 'GRANTED') && (
        <Button
          variant="outline"
          label={t('yachts.grant.disconnect')}
          onPress={() => act(paths.ownerConnectionDisconnect(id))}
          disabled={saving}
        />
      )}
    </View>
  );
};

export default function ConnectionsScreen() {
  const { t } = useI18n();
  const {
    data: providers,
    error: providersError,
    mutate: mutateProviders,
  } = useSWR<Api.OwnerProviderResponse[], Error>(paths.ownerConnectionProviders);
  const { data: grants, error, mutate } = useSWR<Api.OwnerGrantResponse[], Error>(paths.ownerConnections);
  const { data: reviews, mutate: mutateReviews } = useSWR<Api.OwnerReviewResponse[], Error>(paths.ownerReviews);
  const claims = (reviews ?? []).filter(review => review.kind === 'CLAIM' && review.state !== 'WITHDRAWN');
  return (
    <AuthScreen title={t('yachts.connections.title')}>
      <View style={styles.body}>
        <View style={styles.section}>
          <Text accessibilityRole="header" style={styles.title}>
            {t('yachts.connections.request')}
          </Text>
          <Paragraph>{t('yachts.connections.requestHelp')}</Paragraph>
          {providers && <RequestForm providers={providers} onSent={() => mutate()} />}
          {!providers && providersError && <RequestFailed onRetry={() => mutateProviders()} />}
          {!providers && !providersError && <ActivityIndicator color={colors.primary} />}
        </View>
        <View style={styles.section}>
          <Text accessibilityRole="header" style={styles.title}>
            {t('yachts.connections.list')}
          </Text>
          {!grants && error && <RequestFailed onRetry={() => mutate()} />}
          {!grants && !error && <ActivityIndicator color={colors.primary} />}
          {grants?.length === 0 && <Paragraph>{t('yachts.connections.empty')}</Paragraph>}
          {grants?.map(grant => (
            <GrantCard key={grant.id} grant={grant} onChanged={() => mutate()} />
          ))}
        </View>
        <View style={styles.section}>
          <Text accessibilityRole="header" style={styles.title}>
            {t('yachts.claims.title')}
          </Text>
          <Paragraph>{t('yachts.claims.help')}</Paragraph>
          {reviews && claims.length === 0 && <Paragraph>{t('yachts.claims.empty')}</Paragraph>}
          {claims.map(claim => (
            <View key={claim.id} style={styles.claim}>
              <Text style={styles.claimName}>
                {t('yachts.claims.of', { name: claim.listingName ?? claim.listing, key: claim.externalKey ?? '' })}
              </Text>
              <OwnerReviewPanel reviewId={claim.id} onChanged={() => mutateReviews()} />
            </View>
          ))}
        </View>
      </View>
    </AuthScreen>
  );
}

const styles = StyleSheet.create({
  body: { gap: space(10) },
  section: { gap: space(4) },
  title: { fontFamily: fonts.display, fontSize: 20, letterSpacing: -0.3, color: colors.ink },
  card: { gap: space(3), padding: space(4), borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel },
  cardTitle: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  claim: { gap: space(2) },
  claimName: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
});
