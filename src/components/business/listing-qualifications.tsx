import { useState } from 'react';
import { Image, ScrollView, StyleSheet, Text, View } from 'react-native';
import type { ImagePickerAsset } from 'expo-image-picker';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import DocumentField from '@/components/business/document-field';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import SelectField from '@/components/general/select-field';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import { TextLink } from '@/components/general/typography';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formOf, photoFile } from '@/utils/photo';
import type * as Api from '@/utils/shapes/api-types';
import type { QualificationAssocDef } from '@/utils/shapes/listing-def';

type Kind = 'licence' | 'qualification';

const OTHER = 0;

type FormProps = {
  id: string;
  kind: Kind;
  options: Api.QualificationResponse[];
  onAdded: (held: QualificationAssocDef[]) => Promise<unknown>;
};

const AddForm = ({ id, kind, options, onAdded }: FormProps) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const [chosen, setChosen] = useState<number>();
  const [other, setOther] = useState('');
  const [photo, setPhoto] = useState<ImagePickerAsset>();
  const isOther = chosen === OTHER;
  const complete = photo && (isOther ? other.trim() !== '' : chosen !== undefined);

  const onAdd = () =>
    save(async () => {
      if (!photo) return;
      const title: Record<string, string> = isOther ? { other: other.trim() } : { qualification: String(chosen) };
      const form = formOf({ ...title, file: await photoFile(photo), meta: '{}' });
      await onAdded(await api.post<QualificationAssocDef[]>(paths.businessSkipperQualifications(id), form));
    }, 'upload.failed');

  return (
    <>
      <ScrollView contentContainerStyle={styles.form} keyboardShouldPersistTaps="handled">
        <SelectField
          label={t(`listing.crew.licence.${kind}.modal.select`)}
          placeholder={t('listing.crew.licence.select')}
          options={[
            ...options.map(({ id: value, title }) => ({ value, label: title })),
            { value: OTHER, label: t('listing.crew.licence.other') },
          ]}
          value={chosen === undefined ? [] : [chosen]}
          onChange={([picked]) => setChosen(picked)}
        />
        {isOther && (
          <TextField label={t(`listing.crew.licence.${kind}.other`)} value={other} onChangeText={setOther} autoCapitalize="words" />
        )}
        <DocumentField label={t(`listing.crew.licence.${kind}.modal.upload.description`)} photo={photo} onChange={setPhoto} />
        <Alert tone="error" messages={error ? [t(error)] : []} />
      </ScrollView>
      <SheetFooter>
        <View style={styles.action}>
          <Button label={t('listing.crew.licence.add')} onPress={onAdd} disabled={!complete || saving} />
        </View>
      </SheetFooter>
    </>
  );
};

type Props = {
  id: string;
  qualifications?: QualificationAssocDef[];
  options: Api.QualificationResponse[];
  onAdded: (held: QualificationAssocDef[]) => Promise<unknown>;
  onRemove: (qualificationId: number) => Promise<unknown>;
};

const ListingQualifications = ({ id, qualifications = [], options, onAdded, onRemove }: Props) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  const [adding, setAdding] = useState<Kind>();
  const held = qualifications.map(({ qualification }) => qualification?.id);
  const onClose = () => setAdding(undefined);

  return (
    <View style={styles.block}>
      {qualifications.map(({ id: qualificationId, qualification, other, photo }) => {
        const name = qualification?.title ?? other ?? '';
        return (
          <View key={qualificationId} style={styles.row}>
            {photo && <Image source={{ uri: photo.thumbnail ?? photo.original }} style={styles.photo} />}
            <Text style={styles.name}>{name}</Text>
            <TextLink
              accessibilityLabel={t('listing.crew.licence.remove', { name })}
              disabled={saving}
              onPress={() => save(() => onRemove(qualificationId), 'listing.save.failed')}
            >
              {t('app.remove')}
            </TextLink>
          </View>
        );
      })}
      <Alert tone="error" messages={error ? [t(error)] : []} />
      <Button variant="outline" label={t('listing.crew.licence.add-licence')} onPress={() => setAdding('licence')} />
      <Button variant="outline" label={t('listing.crew.licence.add-qualification')} onPress={() => setAdding('qualification')} />
      <Sheet visible={adding !== undefined} title={t(`listing.crew.licence.${adding ?? 'licence'}.modal.title`)} onClose={onClose}>
        {adding && (
          <AddForm
            id={id}
            kind={adding}
            options={options.filter(option => option.type === (adding === 'licence' ? 'LICENCE' : 'GENERIC') && !held.includes(option.id))}
            onAdded={async added => {
              await onAdded(added);
              onClose();
            }}
          />
        )}
      </Sheet>
    </View>
  );
};

export default ListingQualifications;

const styles = StyleSheet.create({
  block: { gap: space(3) },
  row: { flexDirection: 'row', alignItems: 'center', gap: space(3), paddingVertical: space(2) },
  photo: { width: 48, height: 48, borderRadius: radius.control, backgroundColor: colors.tint },
  name: { flex: 1, fontFamily: fonts.sansSemiBold, fontSize: 15, color: colors.ink },
  form: { gap: space(4), padding: space(5) },
  action: { flex: 1 },
});
