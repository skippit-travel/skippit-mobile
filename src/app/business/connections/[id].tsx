import { useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshYachts } from '@/actions/refresh';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import CheckboxField from '@/components/general/checkbox-field';
import OwnerReviewPanel from '@/components/business/yachts/owner-review-panel';
import RequestFailed from '@/components/general/request-failed';
import SelectField from '@/components/general/select-field';
import { TextLink } from '@/components/general/typography';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type * as Api from '@/utils/shapes/api-types';

const PICKABLE: Api.PreviewOutcome[] = ['NEW', 'KNOWN', 'POSSIBLE_MATCH', 'MINE'];

type Target = { label: string; listing?: number };

const NEW_LISTING = 0;

const ImportScreen = ({
  id,
  preview,
  ownYachts,
}: {
  id: string;
  preview: Api.OwnerImportPreviewResponse;
  ownYachts: Api.OwnerYachtTeaserResponse[];
}) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const modes: Api.ImportMode[] = [...(preview.sync ? ['SYNC' as const] : []), ...(preview.once ? ['ONCE' as const] : [])];
  const [mode, setMode] = useState(modes.length ? [0] : []);
  const [presentation, setPresentation] = useState(true);
  const [calendar, setCalendar] = useState(true);
  const [chosen, setChosen] = useState<Record<string, number>>({});
  const [results, setResults] = useState<Api.ImportResult[]>([]);
  const keyOf = (boat: Api.PreviewBoat) => `${boat.scope}:${boat.key}`;
  const nameOf = (boat: Api.PreviewBoat) => boat.name ?? boat.key;

  const targets = (boat: Api.PreviewBoat): Target[] => {
    const claim =
      boat.listing === undefined
        ? []
        : [
            {
              label: t(boat.outcome === 'MINE' ? 'yachts.import.reconnect' : 'yachts.import.claim', {
                name: boat.listingName ?? boat.listing,
              }),
              listing: boat.listing,
            },
          ];
    if (boat.outcome === 'KNOWN' || boat.outcome === 'MINE') return claim;
    const own = ownYachts
      .filter(yacht => yacht.id !== boat.listing)
      .map(yacht => ({ label: t('yachts.import.connectOwn', { name: yacht.name ?? yacht.id }), listing: yacht.id }));
    return [{ label: t('yachts.import.newListing') }, ...claim, ...own];
  };

  function toggle(boat: Api.PreviewBoat, checked: boolean) {
    const next = { ...chosen };
    if (checked) next[keyOf(boat)] = targets(boat)[0]?.listing ?? NEW_LISTING;
    else delete next[keyOf(boat)];
    setChosen(next);
  }

  const onCommit = () =>
    run(async () => {
      const boats = preview.boats
        .filter(boat => chosen[keyOf(boat)] !== undefined)
        .map(boat => {
          const listing = chosen[keyOf(boat)];
          return { scope: boat.scope, key: boat.key, expected: boat.outcome, listing: listing === NEW_LISTING ? undefined : listing };
        });
      const imported = await api.post<Api.OwnerImportResponse>(paths.ownerConnectionImports(id), {
        mode: modes[mode[0]],
        presentation: preview.presentation && presentation,
        calendar: preview.calendar && calendar,
        boats,
      } satisfies Api.OwnerImportDto);
      setResults(imported.results);
      setChosen({});
      await refreshYachts();
    });

  return (
    <View style={authStyles.form}>
      {modes.length > 0 && (
        <SelectField
          label={t('yachts.import.mode')}
          options={modes.map((item, index) => ({ value: index, label: t(`yachts.import.mode.${item}`) }))}
          value={mode}
          onChange={setMode}
        />
      )}
      {preview.presentation && <CheckboxField label={t('yachts.import.presentation')} checked={presentation} onChange={setPresentation} />}
      {preview.calendar && <CheckboxField label={t('yachts.import.calendar')} checked={calendar} onChange={setCalendar} />}
      {preview.boats.map(boat => {
        const key = keyOf(boat);
        const options = targets(boat);
        const pickable = PICKABLE.includes(boat.outcome) && options.length > 0;
        const choice = chosen[key];
        const details = [
          t(`yachts.outcome.${boat.outcome}`),
          boat.listingName,
          boat.operator,
          t('yachts.import.departures', { smart_count: boat.departures }),
        ].filter(Boolean);
        return (
          <View key={key} style={styles.boat}>
            {pickable ? (
              <CheckboxField
                label={t('yachts.import.choose', { name: nameOf(boat) })}
                checked={choice !== undefined}
                onChange={checked => toggle(boat, checked)}
              >
                <Text style={styles.boatName}>{boat.model ? `${nameOf(boat)} · ${boat.model}` : nameOf(boat)}</Text>
              </CheckboxField>
            ) : (
              <Text style={styles.boatName}>{boat.model ? `${nameOf(boat)} · ${boat.model}` : nameOf(boat)}</Text>
            )}
            <Text style={styles.detail}>{details.join(' · ')}</Text>
            {boat.detail && <Text style={styles.detail}>{boat.detail}</Text>}
            {choice !== undefined && options.length > 1 && (
              <SelectField
                label={`${t('app.yachts.target')}: ${nameOf(boat)}`}
                options={options.map(option => ({ value: option.listing ?? NEW_LISTING, label: option.label }))}
                value={[choice]}
                onChange={([next]) => setChosen({ ...chosen, [key]: next })}
              />
            )}
          </View>
        );
      })}
      <Alert tone="error" messages={errors} />
      <Button label={t('yachts.import.commit')} onPress={onCommit} disabled={saving || !modes.length || !Object.keys(chosen).length} />
      {results.length > 0 && (
        <View accessibilityLabel={t('yachts.import.results')} style={styles.results}>
          {results.map(result => (
            <View key={`${result.scope}:${result.key}`} style={styles.result}>
              <Text style={styles.resultText}>
                {t(`yachts.result.${result.outcome}`, { key: result.key })}
                {result.detail ? ` · ${result.detail}` : ''}
              </Text>
              {result.listing !== undefined && result.outcome !== 'REFUSED' && result.outcome !== 'CLAIM_DRAFTED' && (
                <TextLink
                  accessibilityLabel={`${t('yachts.edit')}: ${result.key}`}
                  onPress={() => router.push({ pathname: '/business/yachts/[id]', params: { id: String(result.listing) } })}
                >
                  {t('yachts.edit')}
                </TextLink>
              )}
              {result.outcome === 'CLAIM_DRAFTED' && result.review !== undefined && (
                <OwnerReviewPanel reviewId={result.review} onChanged={refreshYachts} />
              )}
            </View>
          ))}
        </View>
      )}
    </View>
  );
};

export default function ConnectionImportScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { data: preview, error, mutate } = useSWR<Api.OwnerImportPreviewResponse, Error>(paths.ownerConnectionPreview(id));
  const { data: ownYachts, error: yachtsError, mutate: mutateYachts } = useSWR<Api.OwnerYachtTeaserResponse[], Error>(paths.ownerYachts);
  const loaded = preview && ownYachts;
  const failed = error ?? yachtsError;
  return (
    <AuthScreen title={t('yachts.grant.preview')} subtitle={preview?.provider}>
      {!loaded && failed && <RequestFailed onRetry={() => Promise.all([mutate(), mutateYachts()])} />}
      {!loaded && !failed && <ActivityIndicator color={colors.primary} />}
      {preview && ownYachts && <ImportScreen id={id} preview={preview} ownYachts={ownYachts} />}
    </AuthScreen>
  );
}

const styles = StyleSheet.create({
  boat: { gap: space(2), padding: space(4), borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel },
  boatName: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
  detail: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
  results: { gap: space(2) },
  result: { gap: space(1), padding: space(3), borderRadius: radius.control, backgroundColor: colors.tint },
  resultText: { fontFamily: fonts.sans, fontSize: 15, color: colors.body },
});
