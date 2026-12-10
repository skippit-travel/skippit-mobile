import Polyglot from 'node-polyglot';
import phrases from '@/i18n/lang/i18n.en';

const polyglot = new Polyglot({ locale: 'en', phrases });
export const i18n = { t: polyglot.t.bind(polyglot) };

export type Translate = typeof i18n.t;

export default function useI18n() {
  return i18n;
}
