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
      style={({ pressed }) => [styles.card, pressed && styles.pressed]}
    >
      <Avatar name={party.name} photo={party.photo} />
      <View style={styles.main}>
        <View style={styles.top}>
          <Text numberOfLines={1} style={[styles.name, unread && styles.bold]}>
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
  card: { flexDirection: 'row', gap: space(3), padding: space(3), borderRadius: radius.control },
  pressed: { backgroundColor: colors.tint },
  main: { flex: 1, gap: space(0.5) },
  top: { flexDirection: 'row', alignItems: 'center', gap: space(2) },
  name: { flex: 1, fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
  message: { flex: 1, fontFamily: fonts.sans, fontSize: 14, color: colors.body },
  bold: { fontFamily: fonts.sansBold, color: colors.ink },
  time: { fontFamily: fonts.sans, fontSize: 12, color: colors.muted },
  unreadTime: { fontFamily: fonts.sansBold, color: colors.primary },
  dot: { width: 10, height: 10, borderRadius: 5, backgroundColor: colors.primary },
});
