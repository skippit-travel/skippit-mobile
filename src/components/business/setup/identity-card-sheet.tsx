import { useState } from 'react';
import { ScrollView, StyleSheet, View } from 'react-native';
import type { ImagePickerAsset } from 'expo-image-picker';
import api, { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import DocumentField from '@/components/business/document-field';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import { Paragraph } from '@/components/general/typography';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { formOf, photoFile } from '@/utils/photo';

const sides = ['front', 'back'] as const;

type FormProps = { id: string; onSent: () => void; onRefused: () => void };

const IdentityCardForm = ({ id, onSent, onRefused }: FormProps) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const [photos, setPhotos] = useState<Partial<Record<(typeof sides)[number], ImagePickerAsset>>>({});
  const [submitted, setSubmitted] = useState(false);
  const { front, back } = photos;

  function onSubmit() {
    setSubmitted(true);
    if (!front || !back) return;
    save(async () => {
      const form = formOf({ frontFile: await photoFile(front), frontMeta: '{}', backFile: await photoFile(back), backMeta: '{}' });
      try {
        await api.post(paths.businessSkipper(id), form);
      } catch (err) {
        if (!(err instanceof ApiError && err.status === 406)) throw err;
        // the backend names the status only for a listing that is no longer a draft: an earlier try sent it, and its answer got lost
        const sent = Boolean((err.data as { status?: string } | null)?.status);
        if (!sent) return onRefused();
      }
      onSent();
    }, 'upload.failed');
  }

  return (
    <>
      <ScrollView contentContainerStyle={styles.form}>
        <Paragraph>{t('listing.crew.identity.card.description')}</Paragraph>
        {sides.map(side => (
          <DocumentField
            key={side}
            label={t(`listing.crew.identity.card.${side}`)}
            photo={photos[side]}
            error={submitted && !photos[side] ? `listing.crew.identity.card.${side}.required` : undefined}
            onChange={photo => setPhotos(current => ({ ...current, [side]: photo }))}
          />
        ))}
        <Alert tone="error" messages={error ? [t(error)] : []} />
      </ScrollView>
      <SheetFooter>
        <View style={styles.action}>
          <Button label={t('listing.crew.identity.card.submit')} onPress={onSubmit} disabled={saving} />
        </View>
      </SheetFooter>
    </>
  );
};

type Props = FormProps & { visible: boolean; onClose: () => void };

const IdentityCardSheet = ({ visible, onClose, ...props }: Props) => {
  const { t } = useI18n();
  return (
    <Sheet visible={visible} title={t('listing.crew.identity.card.title')} onClose={onClose}>
      <IdentityCardForm {...props} />
    </Sheet>
  );
};

export default IdentityCardSheet;

const styles = StyleSheet.create({
  form: { gap: space(6), padding: space(5) },
  action: { flex: 1 },
});
