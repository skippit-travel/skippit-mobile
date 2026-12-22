const pad = (value: number) => String(value).padStart(2, '0');

export const toIsoDate = (date: Date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;

export function fromIsoDate(value: string) {
  const [year, month, day] = value.split('-').map(Number);
  return new Date(year, month - 1, day);
}

export function toRealDate({ year, month, day }: { year: string; month: string; day: string }) {
  const iso = toIsoDate(new Date(Number(year), Number(month) - 1, Number(day)));
  return year.length === 4 && iso === `${year}-${month.padStart(2, '0')}-${day.padStart(2, '0')}` ? iso : undefined;
}

export const todayIso = () => toIsoDate(new Date());

export const formatDate = (value: string, options: Intl.DateTimeFormatOptions, locale = 'en-US') =>
  fromIsoDate(value).toLocaleDateString(locale, options);

export const formatShortDate = (value: string) => formatDate(value, { day: 'numeric', month: 'short', year: 'numeric' }, 'en-GB');

export const formatLongDate = (value: string) =>
  formatDate(value, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' }, 'en-GB');

export const formatStayDay = (date: string, time?: string) =>
  time ? `${formatLongDate(date)}, ${time.slice(0, 5)}` : formatLongDate(date);

export function formatMoment(dateTime: string) {
  const date = new Date(dateTime);
  return `${formatLongDate(toIsoDate(date))}, ${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

export const formatDayMonth = (value: string) => formatDate(value, { day: 'numeric', month: 'long' }, 'en-GB');

export const formatTripDates = (from: string, to: string) =>
  `${formatDate(from, { day: 'numeric', month: 'short' }, 'en-GB')} – ${formatShortDate(to)}`;

export const formatMonthYear = (dateTime: string) => formatDate(dateTime.slice(0, 10), { month: 'short', year: 'numeric' });

export const nightsBetween = (from: string, to: string) => Math.round((fromIsoDate(to).getTime() - fromIsoDate(from).getTime()) / 86400000);

export function formatTime(value: string) {
  const [hours, minutes] = value.split(':').map(Number);
  return `${hours % 12 || 12}:${pad(minutes)} ${hours < 12 ? 'am' : 'pm'}`;
}

const isToday = (date: Date) => date.toDateString() === new Date().toDateString();

export function formatTeaserTime(dateTime: string) {
  const date = new Date(dateTime);
  if (isToday(date)) return `${pad(date.getHours())}:${pad(date.getMinutes())}`;
  return `${pad(date.getDate())}/${pad(date.getMonth() + 1)}/${date.getFullYear()}`;
}

export const formatMessageTime = (dateTime: string) =>
  new Date(dateTime).toLocaleString('en-US', { month: 'short', day: 'numeric', year: 'numeric', hour: 'numeric', minute: '2-digit' });

export function formatBookDates(from: string, to: string) {
  const sameMonth = from.slice(0, 7) === to.slice(0, 7);
  const start = formatDate(from, sameMonth ? { day: '2-digit' } : { day: '2-digit', month: 'short' }, 'en-GB');
  return `${start} - ${formatDate(to, { day: '2-digit', month: 'short' }, 'en-GB')}, ${to.slice(0, 4)}`;
}
