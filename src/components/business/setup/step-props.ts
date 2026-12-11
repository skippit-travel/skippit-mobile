import type { Saving } from '@/hooks/use-saving';
import type CompanyDef from '@/utils/shapes/company-def';
import type ListingDef from '@/utils/shapes/listing-def';

export type StepProps = Saving & {
  id: string;
  values: ListingDef;
  errorOf: (path: string) => string | undefined;
  change: (fields: Partial<ListingDef>) => void;
  changeCompany: (fields: CompanyDef) => void;
  reload: () => Promise<unknown>;
};
