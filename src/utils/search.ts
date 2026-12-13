import type { Query } from '@/actions/api';
import type PlaceDef from '@/utils/shapes/place-def';
import type * as Api from '@/utils/shapes/api-types';

export type Product = 'SKIPPER' | 'YACHT';
export type Option = { label: string; value: string };

export const SORT_DEFAULT = 'insertedAt:ASC';
export const sortOptions = [SORT_DEFAULT, 'price:ASC', 'price:DESC'];
export const licenceTypes = ['SAILBOAT', 'POWERBOAT'] as const;

export type SearchFilters = {
  sort: string;
  licenceTypes: string[];
  languages: string[];
  categories: string[];
  priceFrom: string;
  priceTo: string;
};

export const defaultFilters: SearchFilters = {
  sort: SORT_DEFAULT,
  licenceTypes: [],
  languages: [],
  categories: [],
  priceFrom: '',
  priceTo: '',
};

export type SearchCriteria = {
  product: Product;
  place: PlaceDef | null;
  from: string | null;
  to: string | null;
  guests: number;
  filters: SearchFilters;
};

export const isDated = (from?: string | null, to?: string | null) => !!from && !!to;

export const priceBasisOf = (product: Product, dated: boolean): Api.PriceBasis =>
  dated ? 'TRIP' : product === 'SKIPPER' ? 'FROM_PER_DAY' : 'FROM_PER_WEEK';

const centsOf = (text: string) => {
  const amount = text.trim() ? Number(text) : NaN;
  return Number.isFinite(amount) && amount >= 0 ? Math.round(amount * 100) : undefined;
};

const minimumOf = (text: string) => centsOf(text) || undefined;

export function searchQuery({ product, place, from, to, guests, filters }: SearchCriteria): Query {
  const skipper = product === 'SKIPPER';
  const dated = isDated(from, to);
  return {
    sort: filters.sort,
    from: dated ? from : undefined,
    to: dated ? to : undefined,
    place: place?.ref,
    types: skipper ? 'SKIPPER' : undefined,
    licenceTypes: skipper ? filters.licenceTypes : undefined,
    languages: skipper ? filters.languages : undefined,
    guests: skipper ? undefined : guests,
    categories: skipper ? undefined : filters.categories,
    priceFrom: minimumOf(filters.priceFrom),
    priceTo: centsOf(filters.priceTo),
  };
}

export function activeFilterCount(filters: SearchFilters, product: Product) {
  const productOnly = product === 'SKIPPER' ? filters.licenceTypes.length + filters.languages.length : filters.categories.length;
  return (
    Number(filters.sort !== SORT_DEFAULT) +
    productOnly +
    Number(minimumOf(filters.priceFrom) !== undefined) +
    Number(centsOf(filters.priceTo) !== undefined)
  );
}
