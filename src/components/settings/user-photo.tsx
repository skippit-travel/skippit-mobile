import { StyleSheet, View } from 'react-native';
import type { ImagePickerOptions } from 'expo-image-picker';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import Alert from '@/components/general/alert';
import Avatar from '@/components/general/avatar';
import Button from '@/components/general/button';
import PhotoButtons from '@/components/general/photo-buttons';
import useSaving from '@/hooks/use-saving';
import useUserPhoto from '@/hooks/use-user-photo';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { uploadUserPhoto } from '@/utils/photo';

const squarePhoto: ImagePickerOptions = { mediaTypes: 'images', allowsEditing: true, aspect: [1, 1] };

const UserPhoto = ({ name }: { name?: string }) => {
  const { t } = useI18n();
  const { photo, reload } = useUserPhoto();
  const { saving, error, save } = useSaving();

  const onDelete = (id?: number) =>
    save(async () => {
      await api.del(paths.mediaFile(id));
      await reload();
    }, 'upload.delete.failed');

  return (
    <View style={styles.block}>
      <View
        accessible={Boolean(photo)}
        accessibilityRole="image"
        accessibilityLabel={photo && t('settings.profile.photo.title')}
        style={styles.photo}
      >
        <Avatar name={name} photo={photo} size={104} />
      </View>
      <PhotoButtons
        options={squarePhoto}
        saving={saving}
        save={save}
        onPick={async asset => {
          await uploadUserPhoto(asset);
          await reload();
        }}
      />
      {photo && <Button variant="outline" label={t('app.photo.delete')} onPress={() => onDelete(photo.id)} disabled={saving} />}
      <Alert tone="error" messages={error ? [t(error)] : []} />
    </View>
  );
};

export default UserPhoto;

const styles = StyleSheet.create({
  block: { gap: space(3), marginBottom: space(4) },
  photo: { alignSelf: 'center' },
});
