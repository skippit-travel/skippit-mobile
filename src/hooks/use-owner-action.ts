import { ApiError } from '@/actions/api';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';

const hasMessage = (data: unknown): data is { message: string } =>
  typeof data === 'object' && data !== null && 'message' in data && typeof data.message === 'string';

const FAILED = 'yachts.failed';

const reasonOf = (error: unknown) => (error instanceof ApiError && hasMessage(error.data) ? error.data.message : FAILED);

const isKey = (reason: string) => reason === FAILED || reason.startsWith('listing.source.');

export default function useOwnerAction() {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  return {
    saving,
    errors: error ? [isKey(error) ? t(error) : error] : [],
    run: (change: () => Promise<unknown>) => save(change, reasonOf),
  };
}
