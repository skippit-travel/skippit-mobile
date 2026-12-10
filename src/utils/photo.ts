import { File } from 'expo-file-system';
import { ImageManipulator, SaveFormat } from 'expo-image-manipulator';
import type { ImagePickerAsset } from 'expo-image-picker';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import type ImageDef from '@/utils/shapes/image-def';

const MAX_SIZE = 1440;

async function shrink({ uri, width, height }: ImagePickerAsset) {
  const photo = ImageManipulator.manipulate(uri);
  if (Math.max(width, height) > MAX_SIZE) photo.resize(width >= height ? { width: MAX_SIZE } : { height: MAX_SIZE });
  const image = await photo.renderAsync();
  return image.saveAsync({ format: SaveFormat.JPEG, compress: 0.8 });
}

export async function uploadUserPhoto(asset: ImagePickerAsset) {
  const { uri } = await shrink(asset);
  const form = new FormData();
  form.append('uploadType', 'USER');
  form.append('file', new File(uri));
  return api.post<ImageDef>(paths.media, form);
}
