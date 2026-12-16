import { useRef, useState } from 'react';
import { ActivityIndicator, FlatList, KeyboardAvoidingView, Pressable, StyleSheet, Text, TextInput, View } from 'react-native';
import { Stack, useIsFocused, useLocalSearchParams } from 'expo-router';
import { useHeaderHeight } from 'expo-router/react-navigation';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { ArrowDown, ChevronRight, SendHorizontal } from 'lucide-react-native';
import useSWR from 'swr';
import { ApiError } from '@/actions/api';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import Avatar from '@/components/general/avatar';
import RequestFailed from '@/components/general/request-failed';
import Sheet from '@/components/general/sheet';
import { Paragraph } from '@/components/general/typography';
import BookingDetails from '@/components/messages/booking-details';
import MessageBubble from '@/components/messages/message-bubble';
import useChat, { type ChatMessage } from '@/hooks/use-chat';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';
import type ConversationDef from '@/utils/shapes/conversation-def';
import { otherParty } from '@/utils/shapes/conversation-def';

const BOTTOM_THRESHOLD = 16;

const ChatBox = ({ conversationId, me }: { conversationId: string; me: number }) => {
  const { t } = useI18n();
  const headerHeight = useHeaderHeight();
  const { bottom } = useSafeAreaInsets();
  const { messages, loaded, hasMore, newestFailed, olderFailed, loadNewest, loadOlder, send } = useChat(conversationId, useIsFocused());
  const [text, setText] = useState('');
  const [atBottom, setAtBottom] = useState(true);
  const newest = messages[0];
  const newestKey = newest?.id ?? newest?.uuid;
  const [seenKey, setSeenKey] = useState(newestKey);
  if (atBottom && seenKey !== newestKey) setSeenKey(newestKey);
  const hasNew = !atBottom && seenKey !== newestKey && newest?.sender.id !== me;
  const list = useRef<FlatList<ChatMessage>>(null);
  const lastMine = messages.find(message => message.sender.id === me);
  const disableSend = !loaded || text.trim() === '';

  function scrollToBottom() {
    list.current?.scrollToOffset({ offset: 0 });
  }

  function onSend() {
    if (disableSend) return;
    send(text.trim(), { id: me });
    setText('');
    scrollToBottom();
  }

  return (
    <View style={[styles.screen, { paddingBottom: bottom }]}>
      <KeyboardAvoidingView style={styles.keyboardArea} behavior="padding" keyboardVerticalOffset={headerHeight}>
        <View style={styles.messagesArea}>
          {!loaded && !newestFailed && <ActivityIndicator color={colors.primary} style={styles.loading} />}
          {!loaded && newestFailed && <RequestFailed onRetry={loadNewest} style={styles.failed} />}
          {loaded && (
            <FlatList
              ref={list}
              inverted
              data={messages}
              keyExtractor={message => message.uuid ?? String(message.id)}
              renderItem={({ item }) => <MessageBubble message={item} mine={item.sender.id === me} showStatus={item === lastMine} />}
              maintainVisibleContentPosition={atBottom ? undefined : { minIndexForVisible: 0 }}
              onEndReached={() => {
                if (hasMore && !olderFailed) void loadOlder();
              }}
              onEndReachedThreshold={0.3}
              ListHeaderComponent={newestFailed ? <RequestFailed onRetry={loadNewest} style={styles.older} /> : undefined}
              ListFooterComponent={
                olderFailed ? (
                  <RequestFailed onRetry={loadOlder} style={styles.older} />
                ) : hasMore ? (
                  <ActivityIndicator color={colors.primary} style={styles.older} />
                ) : undefined
              }
              onScroll={event => {
                const isAtBottom = event.nativeEvent.contentOffset.y < BOTTOM_THRESHOLD;
                if (isAtBottom !== atBottom) setAtBottom(isAtBottom);
              }}
              contentContainerStyle={styles.messages}
            />
          )}
          {!atBottom && (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={hasNew ? t('ScrollToBottom.new') : t('ScrollToBottom.label')}
              onPress={scrollToBottom}
              style={[styles.toBottom, hasNew && styles.toBottomNew]}
            >
              {hasNew ? <Text style={styles.toBottomText}>{t('ScrollToBottom.new')}</Text> : <ArrowDown size={18} color={colors.ink} />}
            </Pressable>
          )}
        </View>
        <View style={styles.composer}>
          <TextInput
            accessibilityLabel={t('ChatBox.input.placeholder')}
            placeholder={t('ChatBox.input.placeholder')}
            placeholderTextColor={colors.muted}
            value={text}
            onChangeText={setText}
            multiline
            style={styles.input}
          />
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('ChatBox.send')}
            accessibilityState={{ disabled: disableSend }}
            disabled={disableSend}
            onPress={onSend}
            style={[styles.send, disableSend && styles.sendDisabled]}
          >
            <SendHorizontal size={22} color={colors.primary} />
          </Pressable>
        </View>
      </KeyboardAvoidingView>
    </View>
  );
};

const Conversation = ({ id, me }: { id: string; me: number }) => {
  const { t } = useI18n();
  const focused = useIsFocused();
  const [detailsOpen, setDetailsOpen] = useState(false);
  if (detailsOpen && !focused) setDetailsOpen(false);
  const { data: conversation, error, mutate } = useSWR<ConversationDef, Error>(paths.conversation(id));
  if (!conversation && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!conversation) {
    if (error instanceof ApiError && error.status === 404)
      return <Paragraph style={styles.failed}>{t('app.conversation.not.found')}</Paragraph>;
    return <RequestFailed onRetry={() => mutate()} style={styles.failed} />;
  }
  const party = otherParty(conversation, me);
  const booking = conversation.booking;
  return (
    <>
      <Stack.Screen
        options={{
          headerTitle: () => (
            <View style={styles.title}>
              <Avatar name={party.name} photo={party.photo} size={38} />
              <View style={styles.party}>
                <Text numberOfLines={1} accessibilityRole="header" style={styles.titleText}>
                  {party.name}
                </Text>
                {booking && (
                  <Text style={styles.subtitle} numberOfLines={1}>
                    {booking.product.name === party.name
                      ? t(booking.product.type === 'SKIPPER' ? 'ProductSummary.skipper' : 'ProductSummary.yacht')
                      : booking.product.name}
                  </Text>
                )}
              </View>
            </View>
          ),
          headerRight: booking
            ? () => (
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('ChatBox.details')}
                  onPress={() => setDetailsOpen(true)}
                  style={styles.details}
                >
                  <Text style={styles.detailsText}>{t('ChatBox.details')}</Text>
                  <ChevronRight color={colors.muted} size={16} />
                </Pressable>
              )
            : undefined,
        }}
      />
      <ChatBox conversationId={id} me={me} />
      {booking && (
        <Sheet visible={detailsOpen} title={t('ChatBox.details')} onClose={() => setDetailsOpen(false)}>
          <BookingDetails booking={booking} me={me} onLeave={() => setDetailsOpen(false)} />
        </Sheet>
      )}
    </>
  );
};

export default function ConversationScreen() {
  const { t } = useI18n();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { initialized, userId } = useAuthenticated();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (userId === undefined) return <LogInPrompt text={t('app.messages.signed.out')} redirect={`/messages/${id}`} />;
  return <Conversation key={`${userId}-${id}`} id={id} me={userId} />;
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.white },
  loading: { flex: 1 },
  keyboardArea: { flex: 1 },
  messagesArea: { flex: 1, borderTopColor: colors.line, borderTopWidth: 1 },
  failed: { flex: 1, padding: space(5) },
  messages: { flexGrow: 1, justifyContent: 'flex-end', gap: space(4), paddingHorizontal: space(5), paddingVertical: space(5) },
  older: { paddingVertical: space(3) },
  title: { flexDirection: 'row', alignItems: 'center', gap: space(2), maxWidth: 220 },
  party: { flexShrink: 1 },
  subtitle: { fontFamily: fonts.sans, color: colors.muted, fontSize: 13 },
  titleText: { fontFamily: fonts.display, fontSize: 17, color: colors.ink },
  details: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(1.5),
    minHeight: 44,
  },
  detailsText: { fontFamily: fonts.sansSemiBold, fontSize: 14, color: colors.marine },
  toBottom: {
    position: 'absolute',
    alignSelf: 'center',
    bottom: space(4),
    minWidth: 40,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: space(3),
    borderRadius: 20,
    borderWidth: 1,
    borderColor: colors.line,
    backgroundColor: colors.white,
    elevation: 3,
  },
  toBottomNew: { paddingHorizontal: space(4), borderWidth: 0, backgroundColor: colors.primary },
  toBottomText: { fontFamily: fonts.sansSemiBold, fontSize: 14, color: colors.white },
  composer: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    marginHorizontal: space(5),
    marginVertical: space(3),
    paddingRight: space(1),
    paddingVertical: space(0.5),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.panel,
  },
  input: {
    flex: 1,
    maxHeight: 120,
    minHeight: 44,
    paddingHorizontal: space(4),
    paddingVertical: space(2.5),
    fontFamily: fonts.sans,
    fontSize: 16,
    color: colors.body,
  },
  send: { width: 44, height: 44, alignItems: 'center', justifyContent: 'center' },
  sendDisabled: { opacity: 0.55 },
});
