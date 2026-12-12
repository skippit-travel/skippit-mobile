import type CompanyDef from '@/utils/shapes/company-def';
import type ListingDef from '@/utils/shapes/listing-def';
import type PhoneDef from '@/utils/shapes/phone-def';
import type { SetupStep } from '@/utils/shapes/listing-def';

export const idsOf = (items: { id: number }[] = []) => items.map(({ id }) => id);

export const toIds = (ids: number[]) => ids.map(id => ({ id }));

export const setupSteps: { step: SetupStep; title: string }[] = [
  { step: 'STEP_1', title: 'listing.crew.aside.personal' },
  { step: 'STEP_2', title: 'listing.crew.aside.profile' },
  { step: 'STEP_3', title: 'listing.crew.aside.licence' },
  { step: 'STEP_4', title: 'listing.crew.aside.company' },
];

export const valueAt = (value: unknown, path: string) =>
  path.split('.').reduce<unknown>((inner, key) => (inner as Record<string, unknown> | undefined)?.[key], value);

const companyDraft = (company?: CompanyDef) =>
  company?.status === 'ACTIVE' ? { id: company.id } : company && { ...company, logo: undefined };

export const draftOf = (
  {
    firstName,
    lastName,
    birthday,
    phone,
    languages,
    bio,
    departureAreas,
    cruisingAreas,
    licenceTypes,
    qualifications,
    company,
  }: ListingDef,
  step: ListingDef['step']
) => ({
  step,
  types: ['SKIPPER'],
  firstName,
  lastName,
  birthday,
  phone,
  languages,
  bio,
  departureAreas: departureAreas?.map(area => area.ref),
  cruisingAreas: cruisingAreas?.map(area => area.ref),
  licenceTypes,
  qualifications: toIds(idsOf(qualifications)),
  company: step === 'STEP_4' ? companyDraft(company) : undefined,
});

export const phoneText = (phone?: PhoneDef) =>
  phone?.rawValue ? [phone.dialCode && `+${phone.dialCode.replace('+', '')}`, phone.rawValue].filter(Boolean).join(' ') : '';
