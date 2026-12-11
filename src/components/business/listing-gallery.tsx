import { Image, Pressable, StyleSheet, View } from 'react-native';
import { X } from 'lucide-react-native';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import Alert from '@/components/general/alert';
import PhotoButtons from '@/components/general/photo-buttons';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, radius, space } from '@/styles/theme';
import { formOf, photoFile } from '@/utils/photo';
import type ImageDef from '@/utils/shapes/image-def';

type Props = { id: string; photos?: ImageDef[]; onChange: () => Promise<unknown> };

const ListingGallery = ({ id, photos = [], onChange }: Props) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();

  const onDelete = (photoId?: number) =>
    save(async () => {
      await api.del(paths.mediaFile(photoId));
      await onChange();
    }, 'upload.delete.failed');

  return (
    <View style={styles.block}>
      {photos.length > 0 && (
        <View style={styles.grid}>
          {photos.map((photo, index) => (
            <View key={photo.id} style={styles.photo}>
              <Image
                accessible
                accessibilityLabel={t('UploadGallery.alt', { index: index + 1 })}
                source={{ uri: photo.small ?? photo.original }}
                style={StyleSheet.absoluteFill}
              />
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('UploadGallery.delete', { index: index + 1 })}
                disabled={saving}
                hitSlop={8}
                onPress={() => onDelete(photo.id)}
                style={styles.delete}
              >
                <X size={16} color={colors.ink} />
              </Pressable>
            </View>
          ))}
        </View>
      )}
      <PhotoButtons
        subject={t('business.listing.profile.edit.photos')}
        saving={saving}
        save={save}
        onPick={async asset => {
          await api.post(paths.media, formOf({ uploadType: 'GALLERY', owner: id, file: await photoFile(asset) }));
          await onChange();
        }}
      />
      <Alert tone="error" messages={error ? [t(error)] : []} />
    </View>
  );
};

export default ListingGallery;

const styles = StyleSheet.create({
  block: { gap: space(4) },
  grid: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  photo: { width: 112, height: 112, overflow: 'hidden', borderRadius: radius.control, backgroundColor: colors.tint },
  delete: {
    position: 'absolute',
    top: space(1.5),
    right: space(1.5),
    padding: space(1),
    borderRadius: 999,
    backgroundColor: colors.white,
  },
});
