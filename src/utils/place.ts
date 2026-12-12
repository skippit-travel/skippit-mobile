import type PlaceDef from '@/utils/shapes/place-def';

export const placeHint = (place: PlaceDef) => place.ancestors.join(', ');

export const placeLabel = (place: PlaceDef) => (place.ancestors.length ? `${place.name}, ${place.ancestors[0]}` : place.name);

export const placeOption = (place: PlaceDef) => ({ value: place.ref, label: place.name, hint: placeHint(place) });
