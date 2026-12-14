import { StyleSheet, Switch, Text, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen from '@/components/auth/auth-screen';
import OwnerReviewPanel from '@/components/business/yachts/owner-review-panel';
import YachtBadges from '@/components/business/yachts/yacht-badges';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import { Paragraph, TextLink } from '@/components/general/typography';
import SettingsRow from '@/components/settings/settings-row';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';

type Section = 'details' | 'photos' | 'departures' | 'calendar' | 'identity';

const Overview = ({ id, yacht, options, editable, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const missing = t('app.settings.missing');
  const shown = yacht.status === 'ACTIVE' || yacht.status === 'HIDDEN';
  const deletable = yacht.status === 'DRAFT' || yacht.status === 'REJECTED';
  const open = (section: Section) => () => router.push({ pathname: `/business/yachts/[id]/${section}`, params: { id } });
  const category = options.categories.find(item => item.id === yacht.category)?.name;
  const join = (labels: (string | number | undefined)[]) => labels.filter(label => label !== undefined && label !== '').join(' · ');
  const alerts = [
    ...(yacht.paused ? [t(`yachts.pausedHelp.${yacht.paused}`)] : []),
    ...(yacht.status === 'DISABLED' ? [t('yachts.suspended')] : []),
  ];

  function onVisible(visible: boolean) {
    run(async () => {
      await api.put(paths.ownerYachtStatus(id), { status: visible ? 'ACTIVE' : 'HIDDEN' });
      await reload();
    });
  }

  const onDelete = () =>
    confirm(t('yachts.deleteConfirm'), t('yachts.delete'), () =>
      run(async () => {
        await api.del(paths.ownerYacht(id));
        await reload();
        router.back();
      })
    );

  return (
    <AuthScreen title={yacht.name || t('yachts.unnamed')}>
      <View style={styles.body}>
        <YachtBadges badges={[{ label: t(`yachts.status.${yacht.status}`) }]} />
        {shown && (
          <View style={styles.visible}>
            <Switch
              accessibilityLabel={t('yachts.visible')}
              value={yacht.status === 'ACTIVE'}
              onValueChange={onVisible}
              disabled={saving}
              trackColor={{ true: colors.primary, false: colors.line }}
              thumbColor={colors.white}
            />
            <Text style={styles.label}>{t('yachts.visible')}</Text>
          </View>
        )}
        <Alert tone="error" messages={alerts} />
        {yacht.status === 'PENDING' && <Paragraph>{t('yachts.lockedHelp')}</Paragraph>}
        {yacht.missing.length > 0 && (
          <Paragraph>{t('yachts.missing', { items: yacht.missing.map(item => t(`yachts.missing.${item}`)).join(', ') })}</Paragraph>
        )}
        <View style={styles.sources}>
          {yacht.sources.map(source => (
            <View key={source.group} accessibilityLabel={t(`yachts.source.${source.group}`)} style={styles.source}>
              <Text style={styles.label}>{t(`yachts.source.${source.group}`)}</Text>
              <Text style={styles.sourceText}>
                {source.editable
                  ? t('yachts.source.local')
                  : t('yachts.source.synced', { provider: source.provider ?? '', connection: source.connection ?? '' })}
              </Text>
            </View>
          ))}
        </View>
        <Alert tone="error" messages={errors} />
        <View>
          <SettingsRow
            label={t('yachts.details')}
            value={join([category, yacht.maxPersons ? `${t('yachts.field.maxPersons')} ${yacht.maxPersons}` : undefined]) || missing}
            onPress={open('details')}
          />
          {editable('SPECS') && !yacht.identityEditable && (
            <SettingsRow label={t('yachts.identity.title')} value={join([yacht.name, yacht.model])} onPress={open('identity')} />
          )}
          <SettingsRow
            label={t('yachts.photos.title')}
            value={yacht.photos.length ? t('app.listing.photos', { smart_count: yacht.photos.length }) : missing}
            onPress={open('photos')}
          />
          <SettingsRow
            label={t('yachts.departures.title')}
            value={yacht.schedules.map(schedule => schedule.departure.name).join(', ') || missing}
            onPress={open('departures')}
          />
          <SettingsRow
            label={t('yachts.calendar')}
            value={yacht.rates.length ? t('yachts.rates.title') : missing}
            onPress={open('calendar')}
          />
        </View>
        {yacht.review && <OwnerReviewPanel key={yacht.review.id} reviewId={yacht.review.id} onChanged={reload} />}
        {yacht.status === 'ACTIVE' && (
          <TextLink onPress={() => router.push({ pathname: '/yachts/[id]', params: { id } })}>{t('app.yachts.preview')}</TextLink>
        )}
        {deletable && <Button variant="danger" label={t('yachts.delete')} onPress={onDelete} disabled={saving} />}
      </View>
    </AuthScreen>
  );
};

export default function OwnerYachtScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Overview id={id} {...editing} />}</YachtScreen>;
}

const styles = StyleSheet.create({
  body: { gap: space(5) },
  visible: { flexDirection: 'row', alignItems: 'center', gap: space(2) },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  sources: { gap: space(2) },
  source: { gap: space(0.5), padding: space(3), borderRadius: radius.control, backgroundColor: colors.tint },
  sourceText: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
