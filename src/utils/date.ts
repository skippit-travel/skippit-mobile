const pad = (value: number) => String(value).padStart(2, '0');

export const toIsoDate = (date: Date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;

export function fromIsoDate(value: string) {
  const [year, month, day] = value.split('-').map(Number);
  return new Date(year, month - 1, day);
}

export const todayIso = () => toIsoDate(new Date());

export const formatDate = (value: string, options: Intl.DateTimeFormatOptions, locale = 'en-US') =>
  fromIsoDate(value).toLocaleDateString(locale, options);

export const formatShortDate = (value: string) => formatDate(value, { day: 'numeric', month: 'short', year: 'numeric' }, 'en-GB');

export const formatLongDate = (value: string) =>
  formatDate(value, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' }, 'en-GB');

export const formatDayMonth = (value: string) => formatDate(value, { day: 'numeric', month: 'long' }, 'en-GB');

export const formatMonthYear = (dateTime: string) => formatDate(dateTime.slice(0, 10), { month: 'short', year: 'numeric' });

export const nightsBetween = (from: string, to: string) => Math.round((fromIsoDate(to).getTime() - fromIsoDate(from).getTime()) / 86400000);

export function formatTime(value: string) {
  const [hours, minutes] = value.split(':').map(Number);
  return `${hours % 12 || 12}:${pad(minutes)} ${hours < 12 ? 'am' : 'pm'}`;
}
