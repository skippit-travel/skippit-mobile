import type { Query } from '@/actions/api';
import type PlaceDef from '@/utils/shapes/place-def';

export type Product = 'SKIPPER' | 'YACHT';
export type Option = { label: string; value: string };

export const SORT_DEFAULT = 'insertedAt:ASC';
export const sortOptions = [SORT_DEFAULT, 'price:ASC', 'price:DESC'];
export const licenceTypes = ['SAILBOAT', 'POWERBOAT'] as const;
export const PRICE_FROM_DEFAULT = 0;
export const PRICE_TO_DEFAULT = 1000;

export type SearchFilters = { sort: string; licenceTypes: string[]; languages: string[]; priceFrom: string; priceTo: string };

export const defaultFilters: SearchFilters = {
  sort: SORT_DEFAULT,
  licenceTypes: [],
  languages: [],
  priceFrom: String(PRICE_FROM_DEFAULT),
  priceTo: String(PRICE_TO_DEFAULT),
};

export type SearchCriteria = { product: Product; place: PlaceDef | null; from: string | null; to: string | null; filters: SearchFilters };

const amountOf = (text: string) => (text.trim() ? Number(text) : NaN);
const priceFromOf = (filters: SearchFilters) => (amountOf(filters.priceFrom) > PRICE_FROM_DEFAULT ? amountOf(filters.priceFrom) : undefined);
const priceToOf = (filters: SearchFilters) => (amountOf(filters.priceTo) < PRICE_TO_DEFAULT ? amountOf(filters.priceTo) : undefined);

export function searchQuery({ product, place, from, to, filters }: SearchCriteria): Query {
  const priceFrom = priceFromOf(filters);
  const priceTo = priceToOf(filters);
  const skipper = product === 'SKIPPER';
  return {
    sort: filters.sort,
    from: from && to ? from : undefined,
    to: from && to ? to : undefined,
    place: place?.ref,
    types: skipper ? 'SKIPPER' : undefined,
    licenceTypes: skipper ? filters.licenceTypes : undefined,
    languages: skipper ? filters.languages : undefined,
    priceFrom: priceFrom === undefined ? undefined : priceFrom * 100,
    priceTo: priceTo === undefined ? undefined : priceTo * 100,
  };
}

export function activeFilterCount(filters: SearchFilters, product: Product) {
  const skipperOnly = product === 'SKIPPER' ? filters.licenceTypes.length + filters.languages.length : 0;
  return (
    Number(filters.sort !== SORT_DEFAULT) +
    skipperOnly +
    Number(priceFromOf(filters) !== undefined) +
    Number(priceToOf(filters) !== undefined)
  );
}
