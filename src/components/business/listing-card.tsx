import { StyleSheet, Switch, Text, View } from 'react-native';
import { router } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshListings } from '@/actions/refresh';
import Alert from '@/components/general/alert';
import Avatar from '@/components/general/avatar';
import { Paragraph, TextLink } from '@/components/general/typography';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';
import type { ListingStatus, ListingTeaserDef } from '@/utils/shapes/listing-def';

const notes: Partial<Record<ListingStatus, string>> = {
  PENDING: 'app.listing.pending',
  REJECTED: 'app.listing.rejected',
};

const ListingCard = ({ listing }: { listing: ListingTeaserDef }) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const { status, name } = listing;
  const id = String(listing.id);
  const active = status === 'ACTIVE';
  const note = notes[status];

  const change = (request: () => Promise<unknown>) =>
    save(async () => {
      await request();
      await refreshListings();
    }, 'app.request.failed');

  function onToggle() {
    const next = active ? 'HIDDEN' : 'ACTIVE';
    confirm(t(`useCrewListings.${next}.message`), t('app.confirm'), () =>
      change(() => api.put(paths.businessSkipperStatus(id), { status: next }))
    );
  }

  const onDelete = () =>
    confirm(t('useCrewListings.delete.message'), t('CrewListingTeaser.delete'), () => change(() => api.del(paths.businessSkipper(id))));

  return (
    <View style={styles.card}>
      <View style={styles.header}>
        <Avatar name={name} photo={listing.userPhoto} size={64} />
        <View style={styles.main}>
          <Text numberOfLines={1} style={styles.name}>
            {name}
          </Text>
          {active || status === 'HIDDEN' ? (
            <View style={styles.status}>
              <Switch
                accessibilityLabel={t(`StatusSwitch.${status}`)}
                value={active}
                onValueChange={onToggle}
                disabled={saving}
                trackColor={{ true: colors.primary, false: colors.line }}
                thumbColor={colors.white}
              />
              <Text style={styles.label}>{t(`StatusSwitch.${status}`)}</Text>
            </View>
          ) : (
            <Text style={[styles.badge, (status === 'REJECTED' || status === 'DISABLED') && styles.refused]}>
              {t(`StatusSwitch.${status}`)}
            </Text>
          )}
        </View>
      </View>
      {note && <Paragraph>{t(note)}</Paragraph>}
      <Alert tone="error" messages={error ? [t(error)] : []} />
      <View style={styles.actions}>
        <TextLink
          onPress={() =>
            router.push({ pathname: status === 'DRAFT' ? '/business/listings/[id]/setup' : '/business/listings/[id]', params: { id } })
          }
        >
          {t('CrewListingTeaser.edit')}
        </TextLink>
        <TextLink onPress={() => router.push({ pathname: '/business/listings/[id]/availability', params: { id } })}>
          {t('CrewListingTeaser.availability')}
        </TextLink>
        <TextLink onPress={() => router.push({ pathname: '/profiles/[id]', params: { id } })}>{t('CrewListingTeaser.preview')}</TextLink>
        <TextLink onPress={onDelete} disabled={saving} style={styles.delete}>
          {t('CrewListingTeaser.delete')}
        </TextLink>
      </View>
    </View>
  );
};

export default ListingCard;

const styles = StyleSheet.create({
  card: { gap: space(4), padding: space(4), borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel },
  header: { flexDirection: 'row', alignItems: 'center', gap: space(4) },
  main: { flex: 1, gap: space(1) },
  name: { fontFamily: fonts.display, fontSize: 18, color: colors.ink },
  status: { flexDirection: 'row', alignItems: 'center', gap: space(2) },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.body },
  badge: {
    alignSelf: 'flex-start',
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.control,
    backgroundColor: colors.tintStrong,
    fontFamily: fonts.sansSemiBold,
    fontSize: 13,
    color: colors.ink,
  },
  refused: { backgroundColor: colors.dangerTint, color: colors.danger },
  actions: { flexDirection: 'row', flexWrap: 'wrap', columnGap: space(5), rowGap: space(3) },
  delete: { color: colors.danger },
});
