import { File } from 'expo-file-system';
import { ImageManipulator, SaveFormat } from 'expo-image-manipulator';
import type { ImagePickerAsset } from 'expo-image-picker';
import api from '@/actions/api';
import { paths } from '@/actions/paths';

const MAX_SIZE = 1440;

async function shrink({ uri, width, height }: ImagePickerAsset) {
  const photo = ImageManipulator.manipulate(uri);
  if (Math.max(width, height) > MAX_SIZE) photo.resize(width >= height ? { width: MAX_SIZE } : { height: MAX_SIZE });
  const image = await photo.renderAsync();
  return image.saveAsync({ format: SaveFormat.JPEG, compress: 0.8 });
}

export const photoFile = async (asset: ImagePickerAsset) => new File((await shrink(asset)).uri);

export function formOf(parts: Record<string, string | File>) {
  const form = new FormData();
  Object.entries(parts).forEach(([name, part]) => form.append(name, part));
  return form;
}

export const uploadUserPhoto = async (asset: ImagePickerAsset) =>
  api.post(paths.media, formOf({ uploadType: 'USER', file: await photoFile(asset) }));
