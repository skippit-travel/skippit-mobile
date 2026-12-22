import type OfferDef from '@/utils/shapes/offer-def';

const euros = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'EUR' });

export const formatCurrency = (value: number) => euros.format(value);

export function offerInEuros(offer?: OfferDef | null): OfferDef | null {
  if (!offer) return null;
  return { amount: offer.amount / 100, commission: offer.commission / 100, vat: offer.vat / 100, total: offer.total / 100 };
}

export const paysForTrip = (booking: { paymentTotal?: number; offer: { total: number } }) =>
  booking.paymentTotal !== undefined && booking.paymentTotal !== booking.offer.total;
