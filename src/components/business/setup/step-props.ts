import type CompanyDef from '@/utils/shapes/company-def';
import type ListingDef from '@/utils/shapes/listing-def';

export type StepProps = {
  id: string;
  values: ListingDef;
  errorOf: (path: string) => string | undefined;
  change: (fields: Partial<ListingDef>) => void;
  changeCompany: (fields: CompanyDef) => void;
  reload: () => Promise<unknown>;
};
