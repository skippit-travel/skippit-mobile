import { useState } from 'react';
import { ActivityIndicator, Pressable, StyleSheet, Text, View } from 'react-native';
import { Trash2 } from 'lucide-react-native';
import useSWR from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import YachtBadges from '@/components/business/yachts/yacht-badges';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import PhotoButtons from '@/components/general/photo-buttons';
import RequestFailed from '@/components/general/request-failed';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import useOwnerAction from '@/hooks/use-owner-action';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatMessageTime } from '@/utils/date';
import { formOf, photoFile } from '@/utils/photo';
import type * as Api from '@/utils/shapes/api-types';

type Props = { reviewId: number; onChanged?: () => Promise<unknown> };

const OPEN_STATES: Api.ReviewState[] = ['DRAFT', 'REJECTED'];

const OwnerReviewPanel = ({ reviewId, onChanged }: Props) => {
  const { t } = useI18n();
  const { data: review, error, mutate } = useSWR<Api.OwnerReviewResponse, Error>(paths.ownerReview(reviewId));
  const { saving, errors, run } = useOwnerAction();
  const picking = useSaving();
  const [note, setNote] = useState('');
  if (!review && error) return <RequestFailed onRetry={() => mutate()} />;
  if (!review) return <ActivityIndicator color={colors.primary} />;
  const editable = OPEN_STATES.includes(review.state);

  const change = (request: () => Promise<unknown>) =>
    run(async () => {
      await request();
      await Promise.all([mutate(), onChanged?.()]);
    });

  return (
    <View accessibilityLabel={t(`yachts.reviewKind.${review.kind}`)} style={styles.panel}>
      <Text accessibilityRole="header" style={styles.title}>
        {t(`yachts.reviewKind.${review.kind}`)}
      </Text>
      <YachtBadges badges={[{ label: t(`yachts.review.${review.state}`) }]} />
      {review.proposal?.name && review.kind !== 'LISTING' && (
        <Paragraph>{t('yachts.review.proposal', { name: review.proposal.name, model: review.proposal.model ?? '' })}</Paragraph>
      )}
      <Alert
        tone="error"
        messages={review.state === 'REJECTED' && review.reason ? [t('yachts.review.reason', { reason: review.reason })] : []}
      />
      {review.state === 'PENDING' && <Paragraph>{t('yachts.review.waiting')}</Paragraph>}
      <Text style={styles.label}>{t('yachts.review.proofs')}</Text>
      {review.proofs.length === 0 && <Paragraph>{t('app.yachts.proofHint')}</Paragraph>}
      {review.proofs.map(proof => (
        <View key={proof.id} style={styles.proof}>
          <Text numberOfLines={1} style={styles.proofName}>
            {proof.name}
          </Text>
          {editable && (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('yachts.review.removeProof', { name: proof.name })}
              hitSlop={8}
              disabled={saving}
              onPress={() => change(() => api.del(paths.ownerReviewProof(reviewId, proof.id)))}
            >
              <Trash2 size={18} color={colors.danger} />
            </Pressable>
          )}
        </View>
      ))}
      {editable && (
        <>
          <PhotoButtons
            subject={t('yachts.review.addProof')}
            saving={picking.saving || saving}
            save={picking.save}
            onPick={async asset => {
              const file = await photoFile(asset);
              await change(() => api.post(paths.ownerReviewProofs(reviewId), formOf({ file })));
            }}
          />
          <Alert tone="error" messages={picking.error ? [t(picking.error)] : []} />
          <TextField
            multiline
            label={t('yachts.review.note')}
            value={note}
            onChangeText={setNote}
            autoCapitalize="sentences"
            maxLength={1000}
          />
        </>
      )}
      <Alert tone="error" messages={errors} />
      {editable && (
        <Button
          label={t('yachts.review.submit')}
          disabled={saving}
          onPress={async () => {
            if (await change(() => api.post(paths.ownerReviewSubmit(reviewId), { note: note.trim() || undefined }))) setNote('');
          }}
        />
      )}
      {review.state === 'PENDING' && (
        <Button
          variant="outline"
          label={t('yachts.review.withdraw')}
          disabled={saving}
          onPress={() => change(() => api.post(paths.ownerReviewWithdraw(reviewId)))}
        />
      )}
      {review.events.map(event => (
        <Text key={`${event.action}-${event.at}`} style={styles.event}>
          {t(`yachts.event.${event.action}`, { actor: event.actor, date: formatMessageTime(event.at) })}
          {event.reason ? ` · ${event.reason}` : ''}
        </Text>
      ))}
    </View>
  );
};

export default OwnerReviewPanel;

const styles = StyleSheet.create({
  panel: { gap: space(3), padding: space(4), borderWidth: 1, borderColor: colors.line, borderRadius: radius.panel },
  title: { fontFamily: fonts.display, fontSize: 18, color: colors.ink },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  proof: { flexDirection: 'row', alignItems: 'center', gap: space(3) },
  proofName: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.body },
  event: { fontFamily: fonts.sans, fontSize: 14, color: colors.muted },
});
