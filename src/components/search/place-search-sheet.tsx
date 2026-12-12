import { useState } from 'react';
import PlaceSheet from '@/components/search/place-sheet';
import usePlaceSearch from '@/hooks/use-place-search';
import { placeOption } from '@/utils/place';
import type { Product } from '@/utils/search';
import type PlaceDef from '@/utils/shapes/place-def';

type Props = {
  visible: boolean;
  title: string;
  product?: Product;
  setup?: boolean;
  anyLabel?: string;
  selected?: PlaceDef | null;
  onClose: () => void;
  onChange: (place: PlaceDef | null) => void;
};

const PlaceSearchSheet = ({ visible, title, product, setup, anyLabel, selected, onClose, onChange }: Props) => {
  const [query, setQuery] = useState('');
  const { places, isLoading } = usePlaceSearch(query, { product, setup, enabled: visible });

  function finish(next: () => void) {
    setQuery('');
    next();
  }

  return (
    <PlaceSheet
      visible={visible}
      title={title}
      options={places.map(placeOption)}
      selected={selected === null ? null : selected?.ref}
      anyLabel={anyLabel}
      search={{ value: query, onChange: setQuery }}
      loading={isLoading}
      onClose={() => finish(onClose)}
      onChange={value => {
        const place = places.find(item => item.ref === value);
        if (value !== null && !place) return;
        finish(() => onChange(place ?? null));
      }}
    />
  );
};

export default PlaceSearchSheet;
