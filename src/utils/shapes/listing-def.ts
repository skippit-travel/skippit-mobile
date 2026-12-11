import type CompanyDef from '@/utils/shapes/company-def';
import type ImageDef from '@/utils/shapes/image-def';
import type PhoneDef from '@/utils/shapes/phone-def';

export type ListingStatus = 'DRAFT' | 'PENDING' | 'ACTIVE' | 'HIDDEN' | 'REJECTED' | 'DISABLED';

export type SetupStep = 'STEP_1' | 'STEP_2' | 'STEP_3' | 'STEP_4';

export type ListingTeaserDef = { id: number; status: ListingStatus; name: string; userPhoto?: ImageDef };

export type QualificationAssocDef = { id: number; other?: string; qualification?: { id: number; title: string }; photo?: ImageDef };

type ListingDef = {
  id: number;
  status: ListingStatus;
  step: 'STEP_0' | SetupStep;
  name?: string;
  firstName?: string;
  lastName?: string;
  birthday?: string;
  phone?: PhoneDef;
  languages?: { id: number; description?: string }[];
  bio?: string;
  galleryPhotos?: ImageDef[];
  regions?: { id: number; name?: string }[];
  areaGroups?: { id: number }[];
  licenceTypes?: string[];
  qualifications?: QualificationAssocDef[];
  company?: CompanyDef;
};

export type ListingErrors = Partial<Record<SetupStep, Record<string, string>>>;

export type ListingResponse = { values: ListingDef; errors: ListingErrors };

export default ListingDef;
