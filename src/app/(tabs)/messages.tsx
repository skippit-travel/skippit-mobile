import { ActivityIndicator, StyleSheet } from 'react-native';
import { paths } from '@/actions/paths';
import { useAuthenticated } from '@/auth/auth-store';
import LogInPrompt from '@/components/auth/log-in-prompt';
import PagedList from '@/components/general/paged-list';
import { Paragraph } from '@/components/general/typography';
import ConversationCard from '@/components/messages/conversation-card';
import useI18n from '@/i18n/use-i18n';
import { colors, space } from '@/styles/theme';
import type ConversationDef from '@/utils/shapes/conversation-def';

export default function MessagesScreen() {
  const { t } = useI18n();
  const { initialized, userId } = useAuthenticated();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (userId === undefined) return <LogInPrompt text={t('app.messages.signed.out')} />;
  return (
    <PagedList<ConversationDef>
      key={userId}
      path={paths.conversations}
      renderItem={conversation => <ConversationCard key={conversation.id} conversation={conversation} me={userId} />}
      empty={<Paragraph>{t('ConversationsHistory.empty')}</Paragraph>}
      listStyle={styles.list}
    />
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1 },
  list: { paddingHorizontal: space(2), paddingVertical: space(2) },
});
