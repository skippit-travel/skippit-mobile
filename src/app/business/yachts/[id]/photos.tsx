import type { ReactNode } from 'react';
import { Image, Pressable, StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { ArrowLeft, ArrowRight, Trash2 } from 'lucide-react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen from '@/components/auth/auth-screen';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import PhotoButtons from '@/components/general/photo-buttons';
import { Paragraph } from '@/components/general/typography';
import useOwnerAction from '@/hooks/use-owner-action';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formOf, photoFile } from '@/utils/photo';
import type * as Api from '@/utils/shapes/api-types';

const Photos = ({ id, yacht, editable, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const picking = useSaving();
  const canEdit = editable('PRESENTATION');
  const uploaded = yacht.photos.flatMap(photo => (photo.id !== undefined && !photo.remote ? [photo.id] : []));

  const change = (request: () => Promise<unknown>) =>
    run(async () => {
      await request();
      await reload();
    });

  function move(photoId: number, offset: number) {
    const from = uploaded.indexOf(photoId);
    const to = from + offset;
    if (to < 0 || to >= uploaded.length) return;
    const order = [...uploaded];
    [order[from], order[to]] = [order[to], order[from]];
    change(() => api.put(paths.ownerYachtPhotos(id), { photos: order }));
  }

  const remove = (photo: Api.OwnerYachtPhoto) =>
    change(() =>
      photo.remote || photo.id === undefined
        ? api.del(paths.ownerYachtRemotePhotos(id), { src: photo.image.original })
        : api.del(paths.ownerYachtPhoto(id, photo.id))
    );

  const iconButton = (label: string, onPress: () => void, icon: ReactNode) => (
    <Pressable accessibilityRole="button" accessibilityLabel={label} hitSlop={6} disabled={saving} onPress={onPress} style={styles.icon}>
      {icon}
    </Pressable>
  );

  return (
    <AuthScreen title={t('yachts.photos.title')}>
      <View style={styles.block}>
        {yacht.photos.length === 0 && <Paragraph>{t('yachts.photos.empty')}</Paragraph>}
        <View style={styles.grid}>
          {yacht.photos.map((photo, index) => {
            const uploadedId = photo.remote ? undefined : photo.id;
            return (
              <View key={photo.id ?? photo.image.original} style={styles.item}>
                <Image
                  accessible
                  accessibilityLabel={t('yachts.photos.alt', { index: index + 1 })}
                  source={{ uri: photo.image.small ?? photo.image.original }}
                  style={styles.photo}
                />
                {photo.remote && <Text style={styles.remote}>{t('yachts.photos.remote')}</Text>}
                {canEdit && (
                  <View style={styles.actions}>
                    {uploadedId !== undefined &&
                      iconButton(t('yachts.photos.earlier'), () => move(uploadedId, -1), <ArrowLeft size={18} color={colors.ink} />)}
                    {uploadedId !== undefined &&
                      iconButton(t('yachts.photos.later'), () => move(uploadedId, 1), <ArrowRight size={18} color={colors.ink} />)}
                    {iconButton(
                      t('yachts.photos.delete', { index: index + 1 }),
                      () => remove(photo),
                      <Trash2 size={18} color={colors.danger} />
                    )}
                  </View>
                )}
              </View>
            );
          })}
        </View>
        <Alert tone="error" messages={errors} />
        {canEdit && (
          <>
            <PhotoButtons
              subject={t('yachts.photos.add')}
              saving={picking.saving || saving}
              save={picking.save}
              onPick={async asset => {
                const file = await photoFile(asset);
                await change(() => api.post(paths.ownerYachtPhotos(id), formOf({ file })));
              }}
            />
            <Alert tone="error" messages={picking.error ? [t(picking.error)] : []} />
          </>
        )}
      </View>
    </AuthScreen>
  );
};

export default function YachtPhotosScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Photos id={id} {...editing} />}</YachtScreen>;
}

const styles = StyleSheet.create({
  block: { gap: space(4) },
  grid: { flexDirection: 'row', flexWrap: 'wrap', gap: space(3) },
  item: { width: 148, gap: space(1.5) },
  photo: { width: 148, height: 111, borderRadius: radius.control, backgroundColor: colors.tint },
  remote: { fontFamily: fonts.sans, fontSize: 12, color: colors.muted },
  actions: { flexDirection: 'row', gap: space(1) },
  icon: { padding: space(2), borderRadius: radius.control, borderWidth: 1, borderColor: colors.line },
});
