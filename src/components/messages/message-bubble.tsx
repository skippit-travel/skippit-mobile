import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatMessageTime } from '@/utils/date';
import type { ChatMessage } from '@/hooks/use-chat';

type Props = { message: ChatMessage; mine: boolean; showStatus: boolean };

const MessageBubble = ({ message, mine, showStatus }: Props) => {
  const { t } = useI18n();
  return (
    <View style={[styles.column, mine ? styles.mine : styles.other]}>
      <Text style={styles.time}>{formatMessageTime(message.insertedAt)}</Text>
      <Text style={[styles.bubble, mine ? styles.mineBubble : styles.otherBubble]}>{message.content}</Text>
      {mine && showStatus && <Text style={styles.time}>{message.pending ? t('app.message.sending') : t(message.status)}</Text>}
    </View>
  );
};

export default MessageBubble;

const styles = StyleSheet.create({
  column: { flexShrink: 1, alignItems: 'flex-start', gap: space(1) },
  mine: { alignItems: 'flex-end', paddingLeft: space(12) },
  other: { paddingRight: space(12) },
  time: { fontFamily: fonts.sans, fontSize: 12, color: colors.muted },
  bubble: {
    maxWidth: '100%',
    paddingHorizontal: space(4),
    paddingVertical: space(3),
    borderRadius: 16,
    fontFamily: fonts.sans,
    fontSize: 16,
    lineHeight: 22,
  },
  mineBubble: { borderBottomRightRadius: 3, backgroundColor: colors.tint, color: colors.ink },
  otherBubble: { borderBottomLeftRadius: 3, backgroundColor: colors.mist, color: colors.ink },
});
