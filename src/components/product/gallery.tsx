import { type ReactElement, useState } from 'react';
import { FlatList, Image, Modal, Platform, Pressable, StyleSheet, Text, View, useWindowDimensions } from 'react-native';
import PagerView from 'react-native-pager-view';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Images, X } from 'lucide-react-native';
import useSWRImmutable from 'swr/immutable';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type ImageDef from '@/utils/shapes/image-def';

type Props = { images: ImageDef[]; portrait?: boolean };

type PhotoPagerProps = {
  images: ImageDef[];
  width: number;
  height: number;
  start?: number;
  index: number;
  onSelect: (index: number) => void;
  renderPhoto: (item: ImageDef, position: number) => ReactElement;
};

const photoKey = (image: ImageDef, position: number) => `${position}-${image.original}`;

const PhotoPager = ({ images, width, height, start = 0, index, onSelect, renderPhoto }: PhotoPagerProps) => {
  if (Platform.OS === 'android') {
    return (
      <PagerView
        style={{ width, height }}
        initialPage={start}
        offscreenPageLimit={1}
        onPageSelected={event => onSelect(event.nativeEvent.position)}
      >
        {images.map((image, position) => (
          <View key={photoKey(image, position)} collapsable={false}>
            {Math.abs(position - index) <= 1 && renderPhoto(image, position)}
          </View>
        ))}
      </PagerView>
    );
  }

  return (
    <FlatList
      data={images}
      horizontal
      pagingEnabled
      showsHorizontalScrollIndicator={false}
      initialNumToRender={2}
      initialScrollIndex={start}
      windowSize={3}
      removeClippedSubviews={false}
      keyExtractor={photoKey}
      getItemLayout={(_, position) => ({ length: width, offset: width * position, index: position })}
      onMomentumScrollEnd={event => onSelect(Math.round(event.nativeEvent.contentOffset.x / width))}
      renderItem={({ item, index: position }) => renderPhoto(item, position)}
    />
  );
};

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
  const { width, height } = useWindowDimensions();
  const [index, setIndex] = useState(start);
  return (
    <Modal visible animationType="fade" statusBarTranslucent onRequestClose={onClose}>
      <View style={styles.viewer}>
        <PhotoPager
          images={images}
          width={width}
          height={height}
          start={start}
          index={index}
          onSelect={setIndex}
          renderPhoto={(item, position) => <ViewerPhoto uri={item.original} label={t('app.gallery.photo', { index: position + 1 })} />}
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

const Gallery = ({ images, portrait }: Props) => {
  const { t } = useI18n();
  const [width, setWidth] = useState(0);
  const [index, setIndex] = useState(0);
  const [viewer, setViewer] = useState<number | null>(null);
  if (!images.length) return null;
  const pair = portrait && images.length > 1;
  const height = width * (portrait ? 0.87 : 0.66);
  return (
    <View onLayout={event => setWidth(event.nativeEvent.layout.width)} style={styles.gallery}>
      {pair ? (
        <View style={styles.pair}>
          {images.slice(0, 2).map((photo, position) => (
            <Pressable
              key={photoKey(photo, position)}
              accessibilityRole="imagebutton"
              accessibilityLabel={t('gallery.open', { index: position + 1 })}
              onPress={() => setViewer(position)}
              style={styles.tile}
            >
              <Image source={{ uri: photo.large ?? photo.original }} style={StyleSheet.absoluteFill} resizeMethod="resize" />
            </Pressable>
          ))}
        </View>
      ) : (
        width > 0 && (
          <PhotoPager
            images={images}
            width={width}
            height={height}
            index={index}
            onSelect={setIndex}
            renderPhoto={(item, position) => (
              <Pressable
                accessibilityRole="imagebutton"
                accessibilityLabel={t('gallery.open', { index: position + 1 })}
                onPress={() => setViewer(position)}
              >
                <Image source={{ uri: item.large ?? item.original }} style={{ width, height }} resizeMethod="resize" resizeMode="cover" />
              </Pressable>
            )}
          />
        )
      )}
      {images.length > 1 && (
        <>
          {!pair && <Text style={styles.position}>{t('app.gallery.position', { index: index + 1, count: images.length })}</Text>}
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('gallery.show.all', { smart_count: images.length })}
            onPress={() => setViewer(0)}
            style={styles.showAll}
          >
            <Images size={16} color={colors.ink} />
            <Text style={styles.showAllText}>{t('app.product.photoCount', { smart_count: images.length })}</Text>
          </Pressable>
        </>
      )}
      {viewer !== null && <PhotoViewer images={images} start={viewer} onClose={() => setViewer(null)} />}
    </View>
  );
};

export default Gallery;

const styles = StyleSheet.create({
  gallery: { overflow: 'hidden', backgroundColor: colors.mist, borderRadius: radius.panel },
  pair: { flexDirection: 'row', gap: space(2), backgroundColor: colors.white, aspectRatio: 1.55 },
  tile: { flex: 1, backgroundColor: colors.mist },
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
    height: 44,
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
