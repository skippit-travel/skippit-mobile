import type { ReactNode } from 'react';
import { KeyboardAvoidingView, Modal, Pressable, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { X } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

type Props = { visible: boolean; title: string; onClose: () => void; children: ReactNode };

const Sheet = ({ visible, title, onClose, children }: Props) => {
  const { t } = useI18n();
  return (
    <Modal visible={visible} animationType="slide" presentationStyle="pageSheet" onRequestClose={onClose}>
      <SafeAreaView edges={['top', 'bottom']} style={styles.sheet}>
        <View style={styles.header}>
          <Text accessibilityRole="header" style={styles.title}>
            {title}
          </Text>
          <Pressable accessibilityRole="button" accessibilityLabel={t('app.sheet.close')} hitSlop={12} onPress={onClose}>
            <X size={24} color={colors.ink} />
          </Pressable>
        </View>
        <KeyboardAvoidingView behavior="padding" style={styles.content}>
          {children}
        </KeyboardAvoidingView>
      </SafeAreaView>
    </Modal>
  );
};

export default Sheet;

export const SheetFooter = ({ children }: { children: ReactNode }) => <View style={styles.footer}>{children}</View>;

const styles = StyleSheet.create({
  sheet: { flex: 1, backgroundColor: colors.white },
  content: { flex: 1 },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: space(5),
    paddingVertical: space(4),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  title: { fontFamily: fonts.display, fontSize: 20, color: colors.ink },
  footer: { flexDirection: 'row', gap: space(3), padding: space(5), borderTopWidth: 1, borderTopColor: colors.line },
});
