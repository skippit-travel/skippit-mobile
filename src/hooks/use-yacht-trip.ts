import { useState } from 'react';
import useSWR from 'swr';
import { paths } from '@/actions/paths';
import type { DateRange } from '@/components/general/date-range-calendar';
import { offerInEuros } from '@/utils/money';
import type PlaceDef from '@/utils/shapes/place-def';
import type YachtDef from '@/utils/shapes/yacht-def';
import type * as Api from '@/utils/shapes/api-types';

type Params = { id: string; from?: string; to?: string; guests?: string; departure?: string };

const uniquePoints = (yacht?: YachtDef) =>
  (yacht?.departures ?? []).reduce<PlaceDef[]>(
    (points, schedule) => (points.some(point => point.ref === schedule.departure.ref) ? points : [...points, schedule.departure]),
    []
  );

const isDay = (value?: string): value is string =>
  !!value && /^\d{4}-\d{2}-\d{2}$/.test(value) && !Number.isNaN(Date.parse(value)) && new Date(value).toISOString().slice(0, 10) === value;

export default function useYachtTrip({ id, from, to, guests, departure }: Params, preview = false) {
  const dated = isDay(from) && isDay(to) && from <= to;
  const guestCount = guests && /^[1-9]\d*$/.test(guests) ? guests : undefined;
  const details = useSWR<YachtDef, Error>(
    preview
      ? paths.ownerYachtPreview(id)
      : [paths.productYacht(id), { ...(dated ? { from, to } : {}), ...(guestCount ? { guests: guestCount } : {}) }],
    {
      keepPreviousData: true,
    }
  );
  const yacht = details.data;
  const points = uniquePoints(yacht);
  const point = points.find(item => item.ref === departure) ?? yacht?.trips?.[0]?.departure ?? points[0];
  const [draft, setDraft] = useState<DateRange>([null, null]);
  const choosingReturn = !!draft[0] && !draft[1];
  const {
    data: calendar,
    error: calendarError,
    mutate: reloadCalendar,
  } = useSWR<Api.YachtCalendarResponse>(
    point && !preview ? [paths.productYachtCalendar(id), { departure: point.ref, ...(choosingReturn ? { from: draft[0] } : {}) }] : null
  );
  const schedules = yacht?.departures.filter(item => item.departure.ref === point?.ref) ?? [];
  const trip = yacht?.trips?.find(item => item.departure.ref === point?.ref);
  const checking = dated && details.isLoading;

  function isDayDisabled(day: string) {
    if (!calendar) return true;
    const [draftFrom] = draft;
    if (choosingReturn && draftFrom) return !(calendar.returns.includes(day) || (day < draftFrom && calendar.arrivals.includes(day)));
    return !calendar.arrivals.includes(day);
  }

  return {
    yacht,
    error: details.error,
    reload: () => details.mutate(),
    points,
    point,
    schedule:
      schedules.find(item => !!from && (!item.validFrom || item.validFrom <= from) && (!item.validTo || from < item.validTo)) ??
      schedules[0],
    availability: {
      isDayDisabled,
      onDraftChange: setDraft,
      offer: dated && yacht && !checking && !details.error ? offerInEuros(trip?.offer) : undefined,
      checking,
      checkFailed: (dated && !!details.error && !!yacht) || !!calendarError,
      retryCheck: () => {
        details.mutate();
        reloadCalendar();
      },
    },
  };
}
