import type * as Api from '@/utils/shapes/api-types';

export type UserTeaserDef = Pick<Api.UserTeaserResponse, 'id'> & Partial<Api.UserTeaserResponse>;

export type MessageStatus = Api.MessageStatus;

export type MessageDef = Omit<Api.MessageResponse, 'id' | 'conversationId' | 'sender'> &
  Partial<Pick<Api.MessageResponse, 'id' | 'conversationId'>> & { sender: UserTeaserDef };

type ConversationDef = Api.ConversationResponse;

export const otherParty = (conversation: ConversationDef, me?: number) =>
  conversation.participant1.id === me ? conversation.participant2 : conversation.participant1;

export default ConversationDef;
