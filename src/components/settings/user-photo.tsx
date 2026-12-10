import { useState } from 'react';
import { Alert as NativeAlert, Linking, StyleSheet, View } from 'react-native';
import {
  launchCameraAsync,
  launchImageLibraryAsync,
  requestCameraPermissionsAsync,
  type ImagePickerOptions,
  type ImagePickerResult,
} from 'expo-image-picker';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import Alert from '@/components/general/alert';
import Avatar from '@/components/general/avatar';
import Button from '@/components/general/button';
import useUserPhoto from '@/hooks/use-user-photo';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { uploadUserPhoto } from '@/utils/photo';

const squarePhoto: ImagePickerOptions = { mediaTypes: 'images', allowsEditing: true, aspect: [1, 1] };

const UserPhoto = ({ name }: { name?: string }) => {
  const { t } = useI18n();
  const { photo, reload } = useUserPhoto();
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string>();

  async function save(change: () => Promise<unknown>, failure: string) {
    setError(undefined);
    setSaving(true);
    try {
      await change();
    } catch {
      setError(failure);
    } finally {
      setSaving(false);
    }
  }

  const upload = (pick: () => Promise<ImagePickerResult>) =>
    save(async () => {
      const { assets } = await pick();
      if (!assets) return;
      await uploadUserPhoto(assets[0]);
      await reload();
    }, 'upload.failed');

  async function onTake() {
    const { granted } = await requestCameraPermissionsAsync();
    if (granted) return upload(() => launchCameraAsync(squarePhoto));
    NativeAlert.alert(t('app.photo.camera.title'), t('app.photo.camera.denied'), [
      { text: t('settings.cancel'), style: 'cancel' },
      { text: t('app.photo.camera.settings'), onPress: () => Linking.openSettings() },
    ]);
  }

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
      <View style={styles.actions}>
        <Button
          variant="outline"
          label={t('app.photo.choose')}
          onPress={() => upload(() => launchImageLibraryAsync(squarePhoto))}
          disabled={saving}
        />
        <Button variant="outline" label={t('app.photo.take')} onPress={onTake} disabled={saving} />
        {photo && <Button variant="outline" label={t('app.photo.delete')} onPress={() => onDelete(photo.id)} disabled={saving} />}
      </View>
      <Alert tone="error" messages={error ? [t(error)] : []} />
    </View>
  );
};

export default UserPhoto;

const styles = StyleSheet.create({
  block: { gap: space(4), marginBottom: space(4) },
  photo: { alignSelf: 'center' },
  actions: { gap: space(3) },
});
