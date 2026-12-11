import { Image, StyleSheet, Text, View } from 'react-native';
import { colors, fonts } from '@/styles/theme';
import type ImageDef from '@/utils/shapes/image-def';

type Props = { name?: string; photo?: ImageDef; size?: number };

const Avatar = ({ name = '', photo, size = 44 }: Props) => (
  <View style={[styles.avatar, { width: size, height: size, borderRadius: size / 2 }]}>
    {photo ? (
      <Image source={{ uri: (size > 52 ? photo.small : photo.thumbnail) ?? photo.original }} style={StyleSheet.absoluteFill} />
    ) : (
      <Text style={[styles.initial, { fontSize: size * 0.4 }]}>{name.slice(0, 1).toUpperCase()}</Text>
    )}
  </View>
);

export default Avatar;

const styles = StyleSheet.create({
  avatar: { overflow: 'hidden', alignItems: 'center', justifyContent: 'center', backgroundColor: colors.tint },
  initial: { fontFamily: fonts.display, color: colors.ink },
});
