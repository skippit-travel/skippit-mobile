import { useState } from 'react';
import { FlatList, Image, Modal, Platform, Pressable, StyleSheet, Text, View, useWindowDimensions } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Images, X } from 'lucide-react-native';
import useSWRImmutable from 'swr/immutable';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type ImageDef from '@/utils/shapes/image-def';

type Props = { images: ImageDef[]; rounded?: boolean };

const pageOf = (offset: number, width: number) => Math.round(offset / width);

const photoListProps = (images: ImageDef[], width: number) => ({
  data: images,
  horizontal: true,
  pagingEnabled: true,
  showsHorizontalScrollIndicator: false,
  initialNumToRender: 2,
  windowSize: 3,
  removeClippedSubviews: false,
  keyExtractor: (image: ImageDef, position: number) => `${position}-${image.original}`,
  getItemLayout: (_: unknown, index: number) => ({ length: width, offset: width * index, index }),
});

const ViewerPhoto = ({ uri, label }: { uri: string; label: string }) => {
  const { width, height } = useWindowDimensions();
  const { data: size = { width, height }, isLoading } = useSWRImmutable(Platform.OS === 'android' ? uri : null, url => Image.getSize(url));
  const scale = Math.min(width / size.width, height / size.height);

  return (
    <View style={[styles.page, { width, height }]}>
      {!isLoading && (
        <Image
          accessibilityLabel={label}
          source={{ uri }}
          style={{ width: size.width * scale, height: size.height * scale }}
          resizeMethod="resize"
          resizeMode="contain"
        />
      )}
    </View>
  );
};

const PhotoViewer = ({ images, start, onClose }: { images: ImageDef[]; start: number; onClose: () => void }) => {
  const { t } = useI18n();
  const { width } = useWindowDimensions();
  const [index, setIndex] = useState(start);
  return (
    <Modal visible animationType="fade" statusBarTranslucent onRequestClose={onClose}>
      <View style={styles.viewer}>
        <FlatList
          {...photoListProps(images, width)}
          initialScrollIndex={start}
          onMomentumScrollEnd={event => setIndex(pageOf(event.nativeEvent.contentOffset.x, width))}
          renderItem={({ item, index: position }) => (
            <ViewerPhoto uri={item.original} label={t('app.gallery.photo', { index: position + 1 })} />
          )}
        />
        <SafeAreaView edges={['top']} style={styles.viewerBar} pointerEvents="box-none">
          <Text style={styles.viewerPosition}>{t('app.gallery.position', { index: index + 1, count: images.length })}</Text>
          <Pressable accessibilityRole="button" accessibilityLabel={t('app.gallery.close')} hitSlop={12} onPress={onClose}>
            <X size={28} color={colors.white} />
          </Pressable>
        </SafeAreaView>
      </View>
    </Modal>
  );
};

const Gallery = ({ images, rounded }: Props) => {
  const { t } = useI18n();
  const [width, setWidth] = useState(0);
  const [index, setIndex] = useState(0);
  const [viewer, setViewer] = useState<number | null>(null);
  if (!images.length) return null;
  return (
    <View onLayout={event => setWidth(event.nativeEvent.layout.width)} style={[styles.gallery, rounded && styles.rounded]}>
      {width > 0 && (
        <FlatList
          {...photoListProps(images, width)}
          onMomentumScrollEnd={event => setIndex(pageOf(event.nativeEvent.contentOffset.x, width))}
          renderItem={({ item, index: position }) => (
            <Pressable
              accessibilityRole="imagebutton"
              accessibilityLabel={t('gallery.open', { index: position + 1 })}
              onPress={() => setViewer(position)}
            >
              <Image
                source={{ uri: item.large ?? item.original }}
                style={{ width, height: width * 0.75 }}
                resizeMethod="resize"
                resizeMode="cover"
              />
            </Pressable>
          )}
        />
      )}
      {images.length > 1 && (
        <>
          <Text style={styles.position}>{t('app.gallery.position', { index: index + 1, count: images.length })}</Text>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('gallery.show.all', { smart_count: images.length })}
            onPress={() => setViewer(0)}
            style={styles.showAll}
          >
            <Images size={16} color={colors.ink} />
            <Text style={styles.showAllText}>{t('gallery.show.all', { smart_count: images.length })}</Text>
          </Pressable>
        </>
      )}
      {viewer !== null && <PhotoViewer images={images} start={viewer} onClose={() => setViewer(null)} />}
    </View>
  );
};

export default Gallery;

const styles = StyleSheet.create({
  gallery: { overflow: 'hidden', backgroundColor: colors.tint },
  rounded: { borderRadius: radius.panel },
  position: {
    position: 'absolute',
    left: space(3),
    bottom: space(3),
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.control,
    backgroundColor: colors.ink,
    fontFamily: fonts.sansSemiBold,
    fontSize: 13,
    color: colors.white,
  },
  showAll: {
    position: 'absolute',
    right: space(3),
    bottom: space(3),
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(2),
    height: 36,
    paddingHorizontal: space(3),
    borderRadius: radius.control,
    borderWidth: 1,
    borderColor: colors.line,
    backgroundColor: colors.white,
  },
  showAllText: { fontFamily: fonts.sansSemiBold, fontSize: 14, color: colors.ink },
  viewer: { flex: 1, backgroundColor: colors.ink },
  page: { alignItems: 'center', justifyContent: 'center' },
  viewerBar: {
    position: 'absolute',
    top: 0,
    left: 0,
    right: 0,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: space(4),
  },
  viewerPosition: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.white },
});
