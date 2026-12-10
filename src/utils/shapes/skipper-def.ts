import type ImageDef from '@/utils/shapes/image-def';
import type OfferDef from '@/utils/shapes/offer-def';

type UserDef = { id: number; name?: string; photo?: ImageDef };

export type SkipperTeaserDef = {
  id: number;
  name: string;
  types?: string[];
  user?: UserDef;
  offer?: OfferDef | null;
  completedTrips?: number;
  insertedAt: string;
};

type SkipperDef = {
  id: number;
  status: string;
  name: string;
  bio?: string;
  types?: string[];
  languages?: { id: number; code: string; description?: string }[];
  areaGroups?: { id: number; code: string }[];
  licenceTypes?: string[];
  qualifications?: { id: number; other?: string; qualification?: { id: number; title: string } }[];
  galleryPhotos?: ImageDef[];
  cv?: { id: number; filename: string; url: string };
  user?: UserDef;
  completedTrips?: number;
  insertedAt: string;
};

export default SkipperDef;
