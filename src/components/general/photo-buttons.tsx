import { Alert as NativeAlert, Linking, StyleSheet, View } from 'react-native';
import {
  launchCameraAsync,
  launchImageLibraryAsync,
  requestCameraPermissionsAsync,
  type ImagePickerAsset,
  type ImagePickerOptions,
  type ImagePickerResult,
} from 'expo-image-picker';
import Button from '@/components/general/button';
import type { Saving } from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';

type Props = Saving & {
  subject?: string;
  options?: ImagePickerOptions;
  onPick: (asset: ImagePickerAsset) => Promise<unknown>;
};

const PhotoButtons = ({ subject, options = { mediaTypes: 'images' }, saving, save, onPick }: Props) => {
  const { t } = useI18n();
  const nameOf = (label: string) => (subject ? `${label}: ${subject}` : label);

  const pickWith = (pick: () => Promise<ImagePickerResult>) =>
    save(async () => {
      const { assets } = await pick();
      if (assets) await onPick(assets[0]);
    }, 'upload.failed');

  async function onTake() {
    const { granted } = await requestCameraPermissionsAsync();
    if (granted) return pickWith(() => launchCameraAsync(options));
    NativeAlert.alert(t('app.photo.camera.title'), t('app.photo.camera.denied'), [
      { text: t('settings.cancel'), style: 'cancel' },
      { text: t('app.photo.camera.settings'), onPress: () => Linking.openSettings() },
    ]);
  }

  return (
    <View style={styles.actions}>
      <Button
        variant="outline"
        label={t('app.photo.choose')}
        accessibilityLabel={nameOf(t('app.photo.choose'))}
        onPress={() => pickWith(() => launchImageLibraryAsync(options))}
        disabled={saving}
      />
      <Button
        variant="outline"
        label={t('app.photo.take')}
        accessibilityLabel={nameOf(t('app.photo.take'))}
        onPress={onTake}
        disabled={saving}
      />
    </View>
  );
};

export default PhotoButtons;

const styles = StyleSheet.create({ actions: { gap: space(3) } });
