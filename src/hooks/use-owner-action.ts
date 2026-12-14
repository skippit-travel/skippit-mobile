import { ApiError } from '@/actions/api';
import useSaving from '@/hooks/use-saving';
import useI18n from '@/i18n/use-i18n';

const hasMessage = (data: unknown): data is { message: string } =>
  typeof data === 'object' && data !== null && 'message' in data && typeof data.message === 'string';

const reasonOf = (error: unknown) => (error instanceof ApiError && hasMessage(error.data) ? error.data.message : 'yachts.failed');

export default function useOwnerAction() {
  const { t } = useI18n();
  const { saving, error, save } = useSaving();
  return {
    saving,
    errors: error ? [t(error, { _: error })] : [],
    run: (change: () => Promise<unknown>) => save(change, reasonOf),
  };
}
