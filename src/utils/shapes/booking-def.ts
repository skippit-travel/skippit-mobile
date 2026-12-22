import type * as Api from '@/utils/shapes/api-types';
import type { UserTeaserDef } from '@/utils/shapes/conversation-def';
import type OfferDef from '@/utils/shapes/offer-def';
import type PlaceDef from '@/utils/shapes/place-def';

export type BookStatus = Api.BookStatus;

export type PaymentStatus = Api.PaymentStatus;

export type CancellationDef = Api.CancellationResponse;

export type BookingProductDef = (Api.SkipperTeaserResponse & { completedTrips?: number }) | Api.YachtTeaserResponse;

export type BookingOverviewDef = Api.BookingOverviewResponse;

export type CreatedBookingDef = Api.CreatedBookingResponse;

type BookingDef = {
  id: number;
  user?: UserTeaserDef;
  insertedAt: string;
  bookStatus: BookStatus;
  paymentStatus: PaymentStatus;
  isHighSeason?: boolean;
  product: BookingProductDef;
  from: string;
  to: string;
  guests: number;
  departure?: PlaceDef;
  offer: OfferDef;
  cancellation?: CancellationDef;
  conversation?: { id: number };
} & Pick<
  Api.BookingDetailsResponse,
  'confirmation' | 'checkInTime' | 'checkOutTime' | 'breakdown' | 'companion' | 'cancellationRefund' | 'paymentTotal' | 'paymentDueAt'
> &
  Partial<Pick<Api.BookingDetailsResponse, 'actions'>>;

export default BookingDef;
