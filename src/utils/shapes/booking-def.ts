import type ImageDef from '@/utils/shapes/image-def';
import type OfferDef from '@/utils/shapes/offer-def';

export type BookStatus = 'APPROVAL_PENDING' | 'APPROVED' | 'REJECTED' | 'CANCELED';

export type PaymentStatus = 'PAYMENT_PENDING' | 'PAYMENT_CONFIRMED';

export type CancellationDef = { fullRefundDate: string; partialRefundDate: string };

export type BookingProductDef =
  | { id: number; type: 'SKIPPER'; name: string; user?: { id: number; photo?: ImageDef }; completedTrips?: number }
  | { id: number; type: 'YACHT'; name: string; image?: Partial<ImageDef> };

export type BookingOverviewDef = {
  product: BookingProductDef;
  offer?: OfferDef | null;
  cancellation?: CancellationDef | null;
  requestParams: { from: string; to: string; guests?: number; departure?: { id: number; name: string } };
};

export type CreatedBookingDef = { bookingId: number; skipPayment: boolean };

type BookingDef = {
  id: number;
  user?: { id: number };
  insertedAt: string;
  bookStatus: BookStatus;
  paymentStatus: PaymentStatus;
  isHighSeason?: boolean;
  product: BookingProductDef;
  from: string;
  to: string;
  guests: number;
  offer: OfferDef;
  cancellation?: CancellationDef;
  conversation?: { id: number };
};

export default BookingDef;
