import type * as Api from '@/utils/shapes/api-types';
import type OfferDef from '@/utils/shapes/offer-def';

export type BookStatus = Api.BookStatus;

export type PaymentStatus = Api.PaymentStatus;

export type CancellationDef = Api.CancellationResponse;

export type BookingProductDef = (Api.SkipperTeaserResponse & { completedTrips?: number }) | Api.YachtTeaserResponse;

export type BookingOverviewDef = Api.BookingOverviewResponse;

export type CreatedBookingDef = Api.CreatedBookingResponse;

type BookingDef = {
  id: number;
  user?: { id: number; name?: string; photo?: ImageDef };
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
