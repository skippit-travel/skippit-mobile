import { useState } from 'react';
import { View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import api from '@/actions/api';
import { paths } from '@/actions/paths';
import AuthScreen, { authStyles } from '@/components/auth/auth-screen';
import YachtScreen, { type YachtEditing } from '@/components/business/yachts/yacht-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import SelectField from '@/components/general/select-field';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import SettingsRow from '@/components/settings/settings-row';
import useOwnerAction from '@/hooks/use-owner-action';
import useI18n from '@/i18n/use-i18n';
import type * as Api from '@/utils/shapes/api-types';

const NUMBERS = ['maxPersons', 'cabins', 'berths', 'wc', 'draught', 'enginePower', 'fuelTank', 'waterTank'] as const;
const IDENTITY = ['name', 'builder', 'model'] as const;
const CHARTER_TYPES: Api.CharterType[] = ['SKIPPERED', 'BAREBOAT'];

type NumberKey = (typeof NUMBERS)[number];

const DECIMALS: NumberKey[] = ['draught', 'enginePower'];

const toNumber = (value: string) => (value.trim() === '' ? undefined : Number(value.replace(',', '.')));
const textOf = (value?: number) => (value === undefined ? '' : String(value));
const single = (id?: number) => (id === undefined ? [] : [id]);

const Details = ({ id, yacht, options, editable, reload }: YachtEditing & { id: string }) => {
  const { t } = useI18n();
  const { saving, errors, run } = useOwnerAction();
  const specs = editable('SPECS');
  const presentation = editable('PRESENTATION');
  const booking = editable('BOOKING');
  const identity = specs && yacht.identityEditable;
  const [texts, setTexts] = useState({
    name: yacht.name ?? '',
    builder: yacht.builder ?? '',
    model: yacht.model ?? '',
    descriptionEn: yacht.descriptionEn ?? '',
    descriptionEl: yacht.descriptionEl ?? '',
  });
  const [numbers, setNumbers] = useState(Object.fromEntries(NUMBERS.map(key => [key, textOf(yacht[key])])) as Record<NumberKey, string>);
  const [category, setCategory] = useState(single(yacht.category));
  const [sailType, setSailType] = useState(single(yacht.sailType));
  const [steeringType, setSteeringType] = useState(single(yacht.steeringType));
  const [equipment, setEquipment] = useState(yacht.equipment.map(item => item.id));
  const [charterType, setCharterType] = useState([CHARTER_TYPES.indexOf(yacht.charterType)]);
  const [submitted, setSubmitted] = useState(false);
  const quantities = new Map(yacht.equipment.map(item => [item.id, item.quantity ?? 1]));
  const optionsOf = (items: Api.YachtOption[]) => items.map(item => ({ value: item.id, label: item.name }));
  const nameOf = (items: Api.YachtOption[], value?: number) => items.find(item => item.id === value)?.name;
  const missingOf = (value: string | number[]) => (submitted && identity && !value.length ? 'app.yachts.required' : undefined);
  const numberError = (key: NumberKey) => {
    const value = toNumber(numbers[key]);
    if (value === undefined) return undefined;
    if (DECIMALS.includes(key)) return Number.isFinite(value) && value >= 0 ? undefined : 'app.yachts.number.decimal';
    return Number.isInteger(value) && value >= 0 ? undefined : 'app.yachts.number.whole';
  };
  const setText = (key: keyof typeof texts) => (value: string) => setTexts(current => ({ ...current, [key]: value }));

  function onSave() {
    setSubmitted(true);
    if (identity && (IDENTITY.some(key => !texts[key].trim()) || !category.length)) return;
    if (specs && NUMBERS.some(numberError)) return;
    run(async () => {
      await api.put(paths.ownerYacht(id), {
        name: texts.name.trim(),
        category: category[0],
        builder: texts.builder.trim() || undefined,
        model: texts.model.trim() || undefined,
        ...Object.fromEntries(NUMBERS.map(key => [key, toNumber(numbers[key])])),
        sailType: sailType[0],
        steeringType: steeringType[0],
        charterType: CHARTER_TYPES[charterType[0]] ?? yacht.charterType,
        descriptionEn: texts.descriptionEn.trim() || undefined,
        descriptionEl: texts.descriptionEl.trim() || undefined,
        equipment: equipment.map(item => ({ id: item, quantity: quantities.get(item) ?? 1 })),
      } satisfies Api.OwnerYachtDetailsDto);
      await reload();
      router.back();
    });
  }

  return (
    <AuthScreen title={t('yachts.details')} subtitle={yacht.status === 'PENDING' ? t('yachts.lockedHelp') : undefined}>
      <View style={authStyles.form}>
        {identity ? (
          <>
            <TextField
              label={t('yachts.field.name')}
              value={texts.name}
              onChangeText={setText('name')}
              autoCapitalize="words"
              maxLength={120}
              error={missingOf(texts.name.trim())}
            />
            <SelectField
              label={t('yachts.field.category')}
              options={optionsOf(options.categories)}
              value={category}
              onChange={setCategory}
              error={missingOf(category)}
            />
            <TextField
              label={t('yachts.field.builder')}
              value={texts.builder}
              onChangeText={setText('builder')}
              autoCapitalize="words"
              maxLength={120}
              error={missingOf(texts.builder.trim())}
            />
            <TextField
              label={t('yachts.field.model')}
              value={texts.model}
              onChangeText={setText('model')}
              autoCapitalize="words"
              maxLength={120}
              error={missingOf(texts.model.trim())}
            />
          </>
        ) : (
          <View>
            <SettingsRow label={t('yachts.field.name')} value={yacht.name ?? ''} />
            <SettingsRow label={t('yachts.field.category')} value={nameOf(options.categories, yacht.category) ?? ''} />
            <SettingsRow label={t('yachts.field.builder')} value={yacht.builder ?? ''} />
            <SettingsRow label={t('yachts.field.model')} value={yacht.model ?? ''} />
          </View>
        )}
        {specs ? (
          <>
            {NUMBERS.map(key => (
              <TextField
                key={key}
                label={t(`yachts.field.${key}`)}
                value={numbers[key]}
                onChangeText={value => setNumbers(current => ({ ...current, [key]: value }))}
                keyboardType={DECIMALS.includes(key) ? 'decimal-pad' : 'number-pad'}
                error={numberError(key)}
              />
            ))}
            <SelectField
              label={t('yachts.field.sailType')}
              options={optionsOf(options.sailTypes)}
              value={sailType}
              onChange={setSailType}
            />
            <SelectField
              label={t('yachts.field.steeringType')}
              options={optionsOf(options.steeringTypes)}
              value={steeringType}
              onChange={setSteeringType}
            />
            <SelectField
              multiple
              label={t('yachts.field.equipment')}
              options={optionsOf(options.equipment)}
              value={equipment}
              onChange={setEquipment}
            />
          </>
        ) : (
          <View>
            {NUMBERS.map(key => (
              <SettingsRow key={key} label={t(`yachts.field.${key}`)} value={textOf(yacht[key])} />
            ))}
            <SettingsRow label={t('yachts.field.sailType')} value={nameOf(options.sailTypes, yacht.sailType) ?? ''} />
            <SettingsRow label={t('yachts.field.steeringType')} value={nameOf(options.steeringTypes, yacht.steeringType) ?? ''} />
          </View>
        )}
        {booking && (
          <SelectField
            label={t('yachts.field.charterType')}
            options={CHARTER_TYPES.map((type, index) => ({ value: index, label: t(`yachts.charter.${type}`) }))}
            value={charterType}
            onChange={setCharterType}
          />
        )}
        {presentation ? (
          <>
            <TextField
              multiline
              label={t('yachts.field.descriptionEn')}
              value={texts.descriptionEn}
              onChangeText={setText('descriptionEn')}
              autoCapitalize="sentences"
              maxLength={5000}
            />
            <TextField
              multiline
              label={t('yachts.field.descriptionEl')}
              value={texts.descriptionEl}
              onChangeText={setText('descriptionEl')}
              autoCapitalize="sentences"
              maxLength={5000}
            />
          </>
        ) : (
          yacht.descriptionEn && <Paragraph>{yacht.descriptionEn}</Paragraph>
        )}
        <Alert tone="error" messages={errors} />
        {(specs || presentation || booking) && <Button label={t('yachts.save')} onPress={onSave} disabled={saving} />}
      </View>
    </AuthScreen>
  );
};

export default function YachtDetailsScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <YachtScreen id={id}>{editing => <Details id={id} {...editing} />}</YachtScreen>;
}
