import { Pressable, StyleSheet, Text, View } from 'react-native';
import { router } from 'expo-router';
import Avatar from '@/components/general/avatar';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import { formatBookDates, formatTeaserTime } from '@/utils/date';
import type ConversationDef from '@/utils/shapes/conversation-def';
import { otherParty } from '@/utils/shapes/conversation-def';

type Props = { conversation: ConversationDef; me?: number };

const ConversationCard = ({ conversation, me }: Props) => {
  const { t } = useI18n();
  const party = otherParty(conversation, me);
  const { lastMessage, booking } = conversation;
  const unread = !!lastMessage?.status && lastMessage.status !== 'READ' && lastMessage.senderId !== me;
  const dates = booking && formatBookDates(booking.from, booking.to);
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={[party.name, unread && t('app.messages.unread')].filter(Boolean).join(', ')}
      onPress={() => router.push({ pathname: '/messages/[id]', params: { id: String(conversation.id) } })}
      style={({ pressed }) => [styles.card, unread && styles.unread, pressed && styles.pressed]}
    >
      <Avatar name={party.name} photo={party.photo} size={50} />
      <View style={styles.main}>
        <View style={styles.top}>
          <Text numberOfLines={1} style={styles.name}>
            {party.name}
          </Text>
          {lastMessage && <Text style={[styles.time, unread && styles.unreadTime]}>{formatTeaserTime(lastMessage.insertedAt)}</Text>}
        </View>
        <View style={styles.top}>
          <Text numberOfLines={1} style={[styles.message, unread && styles.bold]}>
            {lastMessage?.content}
          </Text>
          {unread && <View style={styles.dot} />}
        </View>
        {dates && <Text style={styles.time}>{dates}</Text>}
      </View>
    </Pressable>
  );
};

export default ConversationCard;

const styles = StyleSheet.create({
  card: {
    flexDirection: 'row',
    gap: space(3),
    alignItems: 'center',
    paddingVertical: space(4),
    paddingHorizontal: space(3),
    borderRadius: radius.panel,
  },
  unread: { backgroundColor: colors.tint },
  pressed: { backgroundColor: colors.tintStrong },
  main: { flex: 1, gap: space(1) },
  top: { flexDirection: 'row', alignItems: 'center', gap: space(2) },
  name: { flex: 1, fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  message: { flex: 1, fontFamily: fonts.sans, fontSize: 15, color: colors.muted },
  bold: { fontFamily: fonts.sansBold, color: colors.ink },
  time: { fontFamily: fonts.sans, fontSize: 13, color: colors.muted },
  unreadTime: { fontFamily: fonts.sansBold, color: colors.primary },
  dot: { width: 10, height: 10, borderRadius: 5, backgroundColor: colors.primary },
});
