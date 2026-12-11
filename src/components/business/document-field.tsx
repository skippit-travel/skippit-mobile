import { Image, StyleSheet } from 'react-native';
import type { ImagePickerAsset } from 'expo-image-picker';
import FieldFrame from '@/components/general/field-frame';
import PhotoButtons from '@/components/general/photo-buttons';
import { colors, radius } from '@/styles/theme';

type Props = { label: string; photo?: ImagePickerAsset; error?: string; onChange: (photo: ImagePickerAsset) => void };

const DocumentField = ({ label, photo, error, onChange }: Props) => (
  <FieldFrame label={label} error={error}>
    {photo && <Image accessible accessibilityLabel={label} source={{ uri: photo.uri }} resizeMode="contain" style={styles.photo} />}
    <PhotoButtons subject={label} onPick={async picked => onChange(picked)} />
  </FieldFrame>
);

export default DocumentField;

const styles = StyleSheet.create({ photo: { height: 180, borderRadius: radius.control, backgroundColor: colors.tint } });
