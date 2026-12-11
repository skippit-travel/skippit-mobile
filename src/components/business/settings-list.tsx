import { ActivityIndicator, Pressable, StyleSheet, View } from 'react-native';
import { Trash2 } from 'lucide-react-native';
import api from '@/actions/api';
import AuthScreen from '@/components/auth/auth-screen';
import Alert from '@/components/general/alert';
import Button from '@/components/general/button';
import RequestFailed from '@/components/general/request-failed';
import { Paragraph } from '@/components/general/typography';
import SettingsRow from '@/components/settings/settings-row';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';
import { confirm } from '@/utils/confirm';

type Props<T> = {
  title: string;
  items?: T[];
  failed: boolean;
  reload: () => Promise<unknown>;
  path: string;
  nameOf: (item: T) => string;
  empty: string;
  addLabel: string;
  onAdd: () => void;
  onOpen?: (item: T) => void;
};

const SettingsList = <T extends { id: number }>({
  title,
  items,
  failed,
  reload,
  path,
  nameOf,
  empty,
  addLabel,
  onAdd,
  onOpen,
}: Props<T>) => {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();

  const onDelete = (item: T) =>
    confirm(t('settings.delete', { name: nameOf(item) }), t('app.delete'), () =>
      save(async () => {
        await api.del(`${path}/${item.id}`);
        await reload();
      }, 'app.request.failed')
    );

  return (
    <AuthScreen title={title}>
      {!items && !failed && <ActivityIndicator color={colors.primary} />}
      {failed && <RequestFailed onRetry={() => reload()} />}
      {items?.length === 0 && <Paragraph>{empty}</Paragraph>}
      {items?.map(item => (
        <View key={item.id} style={styles.item}>
          <View style={styles.row}>
            <SettingsRow label={nameOf(item)} onPress={onOpen && (() => onOpen(item))} />
          </View>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('settings.delete', { name: nameOf(item) })}
            accessibilityState={{ disabled: saving }}
            disabled={saving}
            hitSlop={12}
            onPress={() => onDelete(item)}
            style={({ pressed }) => pressed && styles.pressed}
          >
            <Trash2 size={20} color={colors.muted} />
          </Pressable>
        </View>
      ))}
      <View style={styles.footer}>
        <Alert tone="error" messages={error ? [t(error)] : []} />
        {items && <Button variant="outline" label={addLabel} onPress={onAdd} />}
      </View>
    </AuthScreen>
  );
};

export default SettingsList;

const styles = StyleSheet.create({
  item: { flexDirection: 'row', alignItems: 'center', gap: space(4) },
  row: { flex: 1 },
  pressed: { opacity: 0.6 },
  footer: { gap: space(4), marginTop: space(6) },
});
