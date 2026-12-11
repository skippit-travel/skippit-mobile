import { useState } from 'react';
import { Keyboard, StyleSheet, View } from 'react-native';
import { router, useNavigation } from 'expo-router';
import { mutate } from 'swr';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import { refreshListings } from '@/actions/refresh';
import AuthScreen from '@/components/auth/auth-screen';
import CompanyStep from '@/components/business/setup/company-step';
import IdentityCardSheet from '@/components/business/setup/identity-card-sheet';
import LicenceStep from '@/components/business/setup/licence-step';
import PersonalStep from '@/components/business/setup/personal-step';
import ProfileStep from '@/components/business/setup/profile-step';
import SetupSteps from '@/components/business/setup/setup-steps';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import useCompanies from '@/hooks/use-companies';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { space } from '@/styles/theme';
import { draftOf, setupSteps, valueAt } from '@/utils/listing';
import type ListingDef from '@/utils/shapes/listing-def';
import type { ListingResponse } from '@/utils/shapes/listing-def';

const stepForms = { STEP_1: PersonalStep, STEP_2: ProfileStep, STEP_3: LicenceStep, STEP_4: CompanyStep };

type Props = { id: string; listing: ListingResponse; reload: () => Promise<unknown> };

const SetupForm = ({ id, listing, reload }: Props) => {
  const { t } = useI18n();
  const navigation = useNavigation();
  const { saving, error, save } = useSaving();
  const { companies } = useCompanies();
  const [current, setCurrent] = useState(0);
  const [changes, setChanges] = useState<Partial<ListingDef>>({});
  const [incomplete, setIncomplete] = useState(false);
  const [identity, setIdentity] = useState(false);
  const { company: storedCompany, ...storedRest } = listing.values;
  const stored = storedCompany?.status === 'DELETED' ? storedRest : listing.values;
  const values: ListingDef = { ...stored, ...changes };
  const visited = setupSteps.findIndex(({ step }) => step === listing.values.step);
  const { step, title } = setupSteps[current];
  const last = current === setupSteps.length - 1;
  const StepForm = stepForms[step];

  function errorOf(path: string) {
    const code = listing.errors[step]?.[path];
    return code && valueAt(values, path) === valueAt(stored, path) ? `listing.crew.${step}.${path}.${code}` : undefined;
  }

  async function saveDraft(reached: number) {
    Keyboard.dismiss();
    setIncomplete(false);
    const company = values.company ?? (companies?.length === 0 ? {} : undefined);
    const draft = draftOf({ ...values, company }, setupSteps[Math.max(visited, reached)].step);
    const saved = await api.put<ListingResponse>(paths.businessSkipper(id), draft);
    await mutate(paths.businessSkipper(id), saved, { revalidate: false });
    setChanges(latest => (latest === changes ? {} : latest));
    mutate(paths.companies);
    mutate(paths.settingsPersonal);
    refreshListings();
    return saved;
  }

  async function open(target: number) {
    if (await save(() => saveDraft(Math.max(current, target - 1)), 'listing.save.failed')) setCurrent(target);
  }

  async function onExit() {
    if ((await save(() => saveDraft(current), 'listing.save.failed')) && navigation.isFocused()) router.dismissTo('/business/listings');
  }

  const onSubmit = () =>
    save(async () => {
      const { errors } = await saveDraft(current);
      if (Object.keys(errors).length) setIncomplete(true);
      else setIdentity(true);
    }, 'listing.save.failed');

  function closeIdentity() {
    setIdentity(false);
    reload();
    refreshListings();
  }

  return (
    <AuthScreen key={step} title={t(title)}>
      <SetupSteps
        current={step}
        errors={listing.errors}
        visited={setupSteps.slice(0, visited + 1).map(item => item.step)}
        disabled={saving}
        onOpen={target => open(setupSteps.findIndex(item => item.step === target))}
      />
      <View pointerEvents={saving ? 'none' : 'auto'}>
        <StepForm
          id={id}
          values={values}
          saving={saving}
          save={save}
          errorOf={errorOf}
          change={fields => setChanges(latest => ({ ...latest, ...fields }))}
          changeCompany={fields => setChanges(latest => ({ ...latest, company: { ...(latest.company ?? values.company), ...fields } }))}
          reload={reload}
        />
      </View>
      <View style={styles.actions}>
        <Alert tone="error" messages={error ? [t(error)] : incomplete ? [t('app.setup.incomplete')] : []} />
        {last ? (
          <Button label={t('business.listing.profile.submit')} onPress={onSubmit} disabled={saving} />
        ) : (
          <Button label={t('business.listing.profile.next')} onPress={() => open(current + 1)} disabled={saving} />
        )}
        {current > 0 && (
          <Button variant="outline" label={t('business.listing.profile.back')} onPress={() => open(current - 1)} disabled={saving} />
        )}
        <Button variant="outline" label={t('business.listing.profile.save.exit')} onPress={onExit} disabled={saving} />
      </View>
      <IdentityCardSheet
        id={id}
        visible={identity}
        onClose={closeIdentity}
        onRefused={() => {
          closeIdentity();
          setIncomplete(true);
        }}
        onSent={() => {
          setIdentity(false);
          mutate(paths.companies);
          refreshListings();
          if (navigation.isFocused()) router.replace({ pathname: '/business/listings/[id]/availability', params: { id } });
        }}
      />
    </AuthScreen>
  );
};

export default SetupForm;

const styles = StyleSheet.create({ actions: { gap: space(3), paddingTop: space(4) } });
