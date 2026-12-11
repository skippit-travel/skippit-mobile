import type ImageDef from '@/utils/shapes/image-def';
import type PhoneDef from '@/utils/shapes/phone-def';

type CompanyDef = {
  id?: number;
  status?: string;
  registeredName?: string;
  brandName?: string;
  country?: { id: number; name?: string };
  state?: string;
  city?: string;
  zip?: string;
  address?: string;
  address2?: string;
  phone?: PhoneDef;
  email?: string;
  website?: string;
  vatCode?: string;
  vatNumber?: string;
  directorName?: string;
  logo?: ImageDef;
};

export default CompanyDef;
