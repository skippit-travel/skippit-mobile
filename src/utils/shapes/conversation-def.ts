import type BookingDef from '@/utils/shapes/booking-def';
import type ImageDef from '@/utils/shapes/image-def';

export type UserTeaserDef = { id: number; name?: string; photo?: ImageDef };

export type MessageStatus = 'SENT' | 'DELIVERED' | 'READ';

export type MessageDef = {
  id?: number;
  uuid?: string;
  conversationId?: number;
  content: string;
  sender: UserTeaserDef;
  status: MessageStatus;
  insertedAt: string;
};

type ConversationDef = {
  id: number;
  participant1: UserTeaserDef;
  participant2: UserTeaserDef;
  lastMessage?: { content: string; insertedAt: string; senderId?: number; status?: MessageStatus };
  updatedAt?: string;
  booking?: BookingDef;
};

export const otherParty = (conversation: ConversationDef, me?: number) =>
  conversation.participant1.id === me ? conversation.participant2 : conversation.participant1;

export default ConversationDef;
