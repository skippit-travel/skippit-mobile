import { useState } from 'react';
import { ActivityIndicator, FlatList, RefreshControl, ScrollView, StyleSheet } from 'react-native';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import RequestFailed from '@/components/general/request-failed';
import { Paragraph } from '@/components/general/typography';
import ConversationCard from '@/components/messages/conversation-card';
import useConversationsPage, { refreshConversations } from '@/hooks/use-conversations-page';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';

const ConversationsPage = ({ page, me }: { page: number; me: number }) => {
  const { data, error, mutate } = useConversationsPage(page);
  if (data) return data.content.map(conversation => <ConversationCard key={conversation.id} conversation={conversation} me={me} />);
  if (!error) return <ActivityIndicator color={colors.primary} style={styles.more} />;
  return <RequestFailed onRetry={() => mutate()} style={styles.more} />;
};

const ConversationsList = ({ me }: { me: number }) => {
  const { t } = useI18n();
  const [pages, setPages] = useState(1);
  const [refreshing, setRefreshing] = useState(false);
  const { data: first, error, mutate } = useConversationsPage(0);
  const { data: last } = useConversationsPage(pages - 1);
  const hasMore = !!last && last.page.number < last.page.totalPages - 1;

  async function onRefresh() {
    setRefreshing(true);
    try {
      await refreshConversations();
    } finally {
      setRefreshing(false);
    }
  }

  if (!first && !error) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!first) return <RequestFailed onRetry={() => mutate()} style={styles.message} />;
  const refreshControl = <RefreshControl refreshing={refreshing} onRefresh={onRefresh} colors={[colors.primary]} />;
  const refreshFailed = error && (
    <RequestFailed onRetry={() => refreshConversations()} style={first.content.length ? styles.more : undefined} />
  );
  if (!first.content.length) {
    return (
      <ScrollView contentContainerStyle={styles.message} refreshControl={refreshControl}>
        {refreshFailed}
        <Paragraph>{t('ConversationsHistory.empty')}</Paragraph>
      </ScrollView>
    );
  }
  return (
    <FlatList
      data={Array.from({ length: pages }, (_, page) => page)}
      keyExtractor={page => String(page)}
      renderItem={({ item }) => <ConversationsPage page={item} me={me} />}
      onEndReached={() => {
        if (hasMore) setPages(pages + 1);
      }}
      onEndReachedThreshold={0.5}
      refreshControl={refreshControl}
      ListHeaderComponent={refreshFailed}
      contentContainerStyle={styles.list}
    />
  );
};

export default function MessagesScreen() {
  const { t } = useI18n();
  const { initialized, userId } = useAuthenticated();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (userId === undefined) return <LogInPrompt text={t('app.messages.signed.out')} />;
  return <ConversationsList key={userId} me={userId} />;
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  message: { gap: space(4), padding: space(5) },
  list: { paddingHorizontal: space(2), paddingVertical: space(2) },
  more: { paddingVertical: space(4), paddingHorizontal: space(3) },
});
