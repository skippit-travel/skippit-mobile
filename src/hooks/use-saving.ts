import { useState } from 'react';

export type Saving = Pick<ReturnType<typeof useSaving>, 'saving' | 'save'>;

export default function useSaving() {
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string>();

  async function save(change: () => Promise<unknown>, failure: string | ((error: unknown) => string)) {
    setError(undefined);
    setSaving(true);
    try {
      await change();
      return true;
    } catch (err) {
      setError(typeof failure === 'string' ? failure : failure(err));
      return false;
    } finally {
      setSaving(false);
    }
  }

  return { saving, error, save };
}
