import { useState } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import Button from '@/components/general/button';
import Sheet, { SheetFooter } from '@/components/general/sheet';
import TextField from '@/components/general/text-field';
import { Paragraph } from '@/components/general/typography';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatTripDates, formatShortDate } from '@/utils/date';

type Props = {
  from: string;
  to: string;
  onClose: () => void;
  onSave: (price: { amount: number; discount: number }) => void;
  onRemove: () => void;
};

const numberIn = (text: string) => (/^(\d+([.,]\d{1,2})?)?$/.test(text.trim()) ? Number(text.trim().replace(',', '.')) : NaN);

const DailyPriceSheet = ({ from, to, onClose, onSave, onRemove }: Props) => {
  const { t } = useI18n();
  const [amount, setAmount] = useState('');
  const [discount, setDiscount] = useState('');
  const cents = Math.round(numberIn(amount) * 100);
  const percent = numberIn(discount);
  const valid = cents > 0 && Number.isInteger(percent) && percent >= 0 && percent <= 100;
  return (
    <Sheet visible title={t('CostModal.title')} onClose={onClose}>
      <ScrollView contentContainerStyle={styles.form} keyboardShouldPersistTaps="handled">
        <Text style={styles.days}>{from === to ? formatShortDate(from) : formatTripDates(from, to)}</Text>
        <Paragraph>{t('CostModal.description')}</Paragraph>
        <TextField label={t('app.availability.amount')} value={amount} onChangeText={setAmount} keyboardType="decimal-pad" />
        <TextField label={t('app.availability.discount')} value={discount} onChangeText={setDiscount} keyboardType="number-pad" />
        <Button label={t('CostModal.done')} onPress={() => onSave({ amount: cents, discount: percent })} disabled={!valid} />
      </ScrollView>
      <SheetFooter>
        <View style={styles.action}>
          <Button variant="outline" label={t('app.availability.unavailable')} onPress={onRemove} />
        </View>
      </SheetFooter>
    </Sheet>
  );
};

export default DailyPriceSheet;

const styles = StyleSheet.create({
  form: { gap: space(5), padding: space(5) },
  days: { fontFamily: fonts.sansBold, fontSize: 17, color: colors.ink },
  action: { flex: 1 },
});
