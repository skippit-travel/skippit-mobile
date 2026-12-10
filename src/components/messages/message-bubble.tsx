import { StyleSheet, Text, View } from 'react-native';
import Avatar from '@/components/general/avatar';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';
import { formatMessageTime } from '@/utils/date';
import type { ChatMessage } from '@/hooks/use-chat';

type Props = { message: ChatMessage; mine: boolean; showStatus: boolean };

const MessageBubble = ({ message, mine, showStatus }: Props) => {
  const { t } = useI18n();
  const time = <Text style={styles.time}>{formatMessageTime(message.insertedAt)}</Text>;
  if (mine) {
    return (
      <View style={[styles.column, styles.mine]}>
        {time}
        <Text style={[styles.bubble, styles.mineBubble]}>{message.content}</Text>
        {showStatus && <Text style={styles.time}>{message.pending ? t('app.message.sending') : t(message.status)}</Text>}
      </View>
    );
  }
  return (
    <View style={styles.other}>
      <Avatar name={message.sender.name} photo={message.sender.photo} size={32} />
      <View style={styles.column}>
        {time}
        <Text style={[styles.bubble, styles.otherBubble]}>{message.content}</Text>
      </View>
    </View>
  );
};

export default MessageBubble;

const styles = StyleSheet.create({
  column: { flexShrink: 1, alignItems: 'flex-start', gap: space(1) },
  mine: { alignItems: 'flex-end', paddingLeft: space(10) },
  other: { flexDirection: 'row', alignItems: 'flex-end', gap: space(2), paddingRight: space(10) },
  time: { fontFamily: fonts.sans, fontSize: 12, color: colors.muted },
  bubble: {
    maxWidth: '100%',
    paddingHorizontal: space(4),
    paddingVertical: space(2.5),
    borderRadius: 16,
    fontFamily: fonts.sans,
    fontSize: 15,
    lineHeight: 22,
  },
  mineBubble: { borderBottomRightRadius: 6, backgroundColor: colors.ink, color: colors.white },
  otherBubble: { borderBottomLeftRadius: 6, backgroundColor: colors.tint, color: colors.body },
});
