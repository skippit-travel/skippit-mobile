import type * as Api from '@/utils/shapes/api-types';
import type CompanyDef from '@/utils/shapes/company-def';
import type ImageDef from '@/utils/shapes/image-def';
import type PhoneDef from '@/utils/shapes/phone-def';
import type PlaceDef from '@/utils/shapes/place-def';

type Listing = Api.SkipperListingDto;

type Ref<T extends { id: number }> = Pick<T, 'id'> & Partial<T>;

export type SetupStep = Exclude<Api.SkipperStep, 'STEP_0'>;

export type ListingTeaserDef = Api.SkipperListingTeaserResponse;

export type QualificationAssocDef = Ref<Api.SkipperQualificationResponse>;

type ListingDef = Pick<Listing, 'name' | 'firstName' | 'lastName' | 'birthday' | 'bio' | 'licenceTypes'> &
  Required<Pick<Listing, 'id' | 'status' | 'step'>> & {
    phone?: PhoneDef;
    languages?: Ref<Api.LanguageResponse>[];
    galleryPhotos?: ImageDef[];
    departureAreas?: PlaceDef[];
    cruisingAreas?: PlaceDef[];
    qualifications?: QualificationAssocDef[];
    company?: CompanyDef;
  };

export type ListingErrors = Partial<Record<SetupStep, Record<string, string>>>;

export type ListingResponse = { values: ListingDef; errors: ListingErrors };

export default ListingDef;
