import { Image, Linking, StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { CircleUser } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import Button from '@/components/general/button';
import { Heading } from '@/components/general/typography';
import ChipList from '@/components/product/chip-list';
import Gallery from '@/components/product/gallery';
import ProductScreen, { ProductLoading, type TripParams } from '@/components/product/product-screen';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatMonthYear } from '@/utils/date';
import { placeLabel } from '@/utils/place';
import type SkipperDef from '@/utils/shapes/skipper-def';

export default function SkipperProfileScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<TripParams>();
  const { data: profile, error, mutate } = useSWR<SkipperDef, Error>(paths.productCrew(params.id));
  if (!profile) return <ProductLoading error={error} onRetry={() => mutate()} />;

  const photo = profile.user?.photo?.small;
  const photos = profile.galleryPhotos?.filter(image => image.uploadType === 'GALLERY') ?? [];
  const qualifications = profile.qualifications ?? [];
  const cv = profile.cv && 'url' in profile.cv ? profile.cv.url : undefined;
  const details = [
    {
      title: t('BusinessProfile.speaks'),
      items: profile.languages?.map(language => ({ key: language.id ?? '', label: language.description })) ?? [],
    },
    { title: t('BusinessProfile.licence-types'), items: profile.licenceTypes?.map(type => ({ key: type, label: t(type) })) ?? [] },
    { title: t('BusinessProfile.departs'), items: profile.departureAreas?.map(area => ({ key: area.ref, label: placeLabel(area) })) ?? [] },
    { title: t('BusinessProfile.cruises'), items: profile.cruisingAreas?.map(area => ({ key: area.ref, label: placeLabel(area) })) ?? [] },
  ].filter(detail => detail.items.length);
  const facts = [
    profile.types?.map(type => t(`BusinessProfile.type.${type}`)).join(', '),
    profile.completedTrips ? t('BusinessProfile.completedTrips', { smart_count: profile.completedTrips }) : t('BusinessProfile.newMember'),
    t('public.search.tile.member.since', { date: formatMonthYear(profile.insertedAt) }),
  ].filter(Boolean);

  return (
    <ProductScreen product="SKIPPER" {...params}>
      <View style={styles.intro}>
        {photo ? (
          <Image accessibilityIgnoresInvertColors source={{ uri: photo }} style={styles.avatar} />
        ) : (
          <View style={[styles.avatar, styles.avatarPlaceholder]}>
            <CircleUser size={40} color={colors.muted} strokeWidth={1.25} />
          </View>
        )}
        <View style={styles.introText}>
          <Heading>{profile.name}</Heading>
          <Text style={styles.facts}>{facts.join(' · ')}</Text>
        </View>
      </View>
      {profile.bio && (
        <ProductSection title={t('BusinessProfile.about')}>
          <Text style={styles.body}>{profile.bio}</Text>
        </ProductSection>
      )}
      {photos.length > 0 && (
        <ProductSection title={t('BusinessProfile.photos')}>
          <Gallery images={photos} rounded />
        </ProductSection>
      )}
      {details.length > 0 && (
        <ProductSection>
          {details.map(detail => (
            <ChipList key={detail.title} title={detail.title} items={detail.items} />
          ))}
        </ProductSection>
      )}
      {(qualifications.length > 0 || cv) && (
        <ProductSection title={qualifications.length ? t('BusinessProfile.qualifications') : undefined}>
          {qualifications.map(assoc => (
            <Text key={assoc.id} style={styles.body}>
              {assoc.qualification?.title ?? assoc.other}
            </Text>
          ))}
          {cv && <Button variant="outline" label={t('BusinessProfile.cv')} onPress={() => Linking.openURL(cv)} />}
        </ProductSection>
      )}
    </ProductScreen>
  );
}

const styles = StyleSheet.create({
  intro: { flexDirection: 'row', alignItems: 'center', gap: space(4), paddingBottom: space(6) },
  avatar: { width: 80, height: 80, borderRadius: 40, backgroundColor: colors.tint },
  avatarPlaceholder: { alignItems: 'center', justifyContent: 'center' },
  introText: { flex: 1, gap: space(1) },
  facts: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.muted },
  body: { fontFamily: fonts.sans, fontSize: 16, lineHeight: 24, color: colors.body },
});
