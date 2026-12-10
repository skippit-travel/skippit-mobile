import { useState } from 'react';

type Values = Record<string, string | boolean>;
export type FormErrors<V extends Values> = Partial<Record<keyof V, string>>;

export default function useForm<V extends Values>(initialValues: V, validate: (values: V) => FormErrors<V>) {
  const [values, setValues] = useState(initialValues);
  const [submitted, setSubmitted] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const errors: FormErrors<V> = submitted ? validate(values) : {};

  const setValue =
    <K extends keyof V>(field: K) =>
    (value: V[K]) =>
      setValues(current => ({ ...current, [field]: value }));

  async function submit(onValid: (values: V) => Promise<unknown>) {
    setSubmitted(true);
    if (Object.keys(validate(values)).length) return;
    setSubmitting(true);
    try {
      await onValid(values);
    } finally {
      setSubmitting(false);
    }
  }

  function reset() {
    setValues(initialValues);
    setSubmitted(false);
  }

  return { values, errors, setValue, submit, submitting, reset };
}
