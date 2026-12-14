import { useState } from 'react';
import { View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import OwnerReviewPanel from '@/components/business/yachts/owner-review-panel';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import type * as Api from '@/utils/shapes/api-types';

const Identity = ({ id, yacht, options, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const review = yacht.identityReview;
  const proposal = review?.proposal;
  const [name, setName] = useState(proposal?.name ?? yacht.name ?? '');
  const [builder, setBuilder] = useState(proposal?.builder ?? yacht.builder ?? '');
  const [model, setModel] = useState(proposal?.model ?? yacht.model ?? '');
  const [category, setCategory] = useState([proposal?.category ?? yacht.category].filter(value => value !== undefined));
  const complete = [name, builder, model].every(value => value.trim()) && category.length > 0;

  const onPropose = () =>
    run(async () => {
      await api.post(paths.ownerYachtIdentity(id), {
        name: name.trim(),
        category: category[0],
        builder: builder.trim(),
        model: model.trim(),
      } satisfies Api.OwnerIdentityDto);
      await reload();
    });

  return (
    <AuthScreen title={t('yachts.identity.title')} subtitle={t('yachts.identity.help')}>
      <View style={authStyles.form}>
        {review?.state !== 'PENDING' && (
          <>
            <TextField label={t('yachts.field.name')} value={name} onChangeText={setName} autoCapitalize="words" maxLength={120} />
            <SelectField
              label={t('yachts.field.category')}
              options={options.categories.map(item => ({ value: item.id, label: item.name }))}
              value={category}
              onChange={setCategory}
            />
            <TextField label={t('yachts.field.builder')} value={builder} onChangeText={setBuilder} autoCapitalize="words" maxLength={120} />
            <TextField label={t('yachts.field.model')} value={model} onChangeText={setModel} autoCapitalize="words" maxLength={120} />
            <Alert tone="error" messages={errors} />
            <Button variant="outline" label={t('yachts.identity.propose')} onPress={onPropose} disabled={saving || !complete} />
          </>
        )}
        {review && <OwnerReviewPanel key={review.id} reviewId={review.id} onChanged={reload} />}
      </View>
    </AuthScreen>
  );
};

export default function YachtIdentityScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Identity id={id} {...editing} />}</YachtScreen>;
}
