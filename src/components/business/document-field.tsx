import { Image, StyleSheet } from 'react-native';
import type { ImagePickerAsset } from 'expo-image-picker';
import Alert from '@/components/general/alert';
import FieldFrame from '@/components/general/field-frame';
import PhotoButtons from '@/components/general/photo-buttons';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, radius } from '@/styles/theme';

type Props = { label: string; photo?: ImagePickerAsset; error?: string; onChange: (photo: ImagePickerAsset) => void };

const DocumentField = ({ label, photo, error, onChange }: Props) => {
  const { t } = useI18n();
  const { saving, error: failure, save } = useSaving();
  return (
    <FieldFrame label={label} error={error}>
      {photo && <Image accessible accessibilityLabel={label} source={{ uri: photo.uri }} resizeMode="contain" style={styles.photo} />}
      <PhotoButtons subject={label} saving={saving} save={save} onPick={async picked => onChange(picked)} />
      <Alert tone="error" messages={failure ? [t(failure)] : []} />
    </FieldFrame>
  );
};

export default DocumentField;

const styles = StyleSheet.create({ photo: { height: 180, borderRadius: radius.control, backgroundColor: colors.tint } });
