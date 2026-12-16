import { Linking, StyleSheet, Text, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { Anchor, Award, CalendarCheck, Compass, Languages, Sailboat, ShipWheel, Star, type LucideIcon } from 'lucide-react-native';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import Button from '@/components/general/button';
import Gallery from '@/components/product/gallery';
import ProductIntro from '@/components/product/product-intro';
import ProductScreen, { ProductLoading, type TripParams } from '@/components/product/product-screen';
import ProductSection from '@/components/product/product-section';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatMonthYear } from '@/utils/date';
import { placeLabel } from '@/utils/place';
import type * as Api from '@/utils/shapes/api-types';
import type SkipperDef from '@/utils/shapes/skipper-def';

const Detail = ({ icon: Icon, title, items }: { icon: LucideIcon; title: string; items?: string[] }) => {
  if (!items?.length) return null;
  return (
    <View style={styles.detail}>
      <Icon size={21} strokeWidth={1.7} color={colors.marine} />
      <View style={styles.copy}>
        <Text style={styles.title}>{title}</Text>
        <Text style={styles.value}>{items.join(' · ')}</Text>
      </View>
    </View>
  );
};

const Reviews = ({ id }: { id: number }) => {
  const { t } = useI18n();
  const { data } = useSWR<Api.ReviewResponse[]>([paths.reviews, { crew: id }]);
  if (!data?.length) return null;
  return (
    <ProductSection title={t('app.product.reviews')}>
      {data.map(review => (
        <View key={review.id} style={styles.review}>
          <View accessible accessibilityLabel={t('app.product.rating', { rating: review.rating })} style={styles.stars}>
            {[1, 2, 3, 4, 5].map(star => (
              <Star key={star} color={colors.marine} fill={star <= review.rating ? colors.marine : colors.mist} size={16} />
            ))}
          </View>
          {review.description && <Text style={styles.quote}>{review.description}</Text>}
          <View>
            <Text style={styles.title}>
              {[review.user.firstName, review.user.lastName].filter(Boolean).join(' ') || t('Review.anonymous')}
            </Text>
            <Text style={styles.value}>{formatMonthYear(review.insertedAt)}</Text>
          </View>
        </View>
      ))}
    </ProductSection>
  );
};

export default function SkipperProfileScreen() {
  const { t } = useI18n();
  const params = useLocalSearchParams<TripParams>();
  const { data: profile, error, mutate } = useSWR<SkipperDef, Error>(paths.productCrew(params.id));
  if (!profile) return <ProductLoading error={error} onRetry={() => mutate()} />;

  const portrait = profile.user?.photo;
  const gallery = profile.galleryPhotos?.filter(image => image.uploadType === 'GALLERY') ?? [];
  const photos = portrait ? [portrait, ...gallery] : gallery;
  const cv = profile.cv && 'url' in profile.cv ? profile.cv.url : undefined;
  const languages = profile.languages?.flatMap(language => (language.description ? [language.description] : []));
  const licences = profile.licenceTypes?.map(type => t(type));
  const qualifications = profile.qualifications?.flatMap(assoc => assoc.qualification?.title || assoc.other || []);
  const departures = profile.departureAreas?.map(placeLabel);
  const cruising = profile.cruisingAreas?.map(placeLabel);

  return (
    <ProductScreen product="SKIPPER" {...params} header={photos.length ? <Gallery images={photos} portrait={!!portrait} /> : null}>
      <ProductIntro
        name={profile.name}
        type={profile.types?.map(type => t(`BusinessProfile.type.${type}`)).join(' / ')}
        place={departures?.join(' · ')}
        facts={[
          {
            icon: Sailboat,
            label: profile.completedTrips
              ? t('BusinessProfile.completedTrips', { smart_count: profile.completedTrips })
              : t('BusinessProfile.newMember'),
          },
          { icon: CalendarCheck, label: t('public.search.tile.member.since', { date: formatMonthYear(profile.insertedAt) }) },
          { icon: Languages, label: languages?.join(', ') },
        ]}
        description={profile.bio}
      />
      {(!!departures?.length || !!cruising?.length) && (
        <ProductSection title={t('app.product.sailing')}>
          <Detail icon={Anchor} title={t('BusinessProfile.departs')} items={departures} />
          <Detail icon={Compass} title={t('BusinessProfile.cruises')} items={cruising} />
        </ProductSection>
      )}
      {(!!licences?.length || !!qualifications?.length || !!languages?.length || !!cv) && (
        <ProductSection title={t('app.product.experience')}>
          <Detail icon={ShipWheel} title={t('BusinessProfile.licence-types')} items={licences} />
          <Detail icon={Award} title={t('BusinessProfile.qualifications')} items={qualifications} />
          <Detail icon={Languages} title={t('BusinessProfile.speaks')} items={languages} />
          {cv && <Button variant="outline" label={t('BusinessProfile.cv')} onPress={() => Linking.openURL(cv)} />}
        </ProductSection>
      )}
      <Reviews id={profile.id} />
    </ProductScreen>
  );
}

const styles = StyleSheet.create({
  detail: { flexDirection: 'row', gap: space(3), paddingVertical: space(1) },
  copy: { flex: 1, gap: space(0.5) },
  title: { fontFamily: fonts.sansBold, fontSize: 16, color: colors.ink },
  value: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.muted },
  review: { borderRadius: radius.panel, padding: space(4), gap: space(3), backgroundColor: colors.mist },
  stars: { flexDirection: 'row', gap: space(1) },
  quote: { fontFamily: fonts.sans, fontSize: 17, lineHeight: 26, color: colors.body },
});
