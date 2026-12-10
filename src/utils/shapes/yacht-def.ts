import type ImageDef from '@/utils/shapes/image-def';
import type OfferDef from '@/utils/shapes/offer-def';

type PricedOptionDef = { id: number; label: string; amount: string; priceMeasure: string };

export type YachtTeaserDef = {
  id: number;
  name: string;
  image?: ImageDef;
  insertedAt?: string;
  offer?: OfferDef | null;
};

type YachtDef = {
  id: number;
  name: string;
  location?: { id: number; name: string; latitude?: number; longitude?: number };
  draught?: number;
  enginePower?: number;
  fuelTank?: number;
  waterTank?: number;
  wc?: number;
  cabins?: number;
  berths?: number;
  maxPersons?: number;
  checkInTime?: string;
  checkOutTime?: string;
  checkInDays?: string[];
  checkOutDays?: string[];
  model?: { name: string; beam?: number; length?: number };
  sailType?: { id: number; name: string };
  equipment?: { id?: number; name?: string; equipmentCategory?: { name?: string } }[];
  images?: ImageDef[];
  extraServices?: PricedOptionDef[];
  extraEquipment?: PricedOptionDef[];
};

export default YachtDef;
