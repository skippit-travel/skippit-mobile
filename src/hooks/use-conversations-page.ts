import useSWR, { mutate } from 'swr';
import { paths } from '@/actions/paths';
import type ConversationDef from '@/utils/shapes/conversation-def';
import type PageDef from '@/utils/shapes/page-def';

export const refreshConversations = () => mutate(key => Array.isArray(key) && key[0] === paths.conversations);

export default function useConversationsPage(page: number) {
  return useSWR<PageDef<ConversationDef>, Error>([paths.conversations, { page }]);
}
