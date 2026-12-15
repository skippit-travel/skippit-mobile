const { defineConfig } = require('eslint/config');
const expoConfig = require('eslint-config-expo/flat');
const prettier = require('eslint-config-prettier');

const bannedHooks = {
  name: 'react',
  importNames: ['useEffect', 'useLayoutEffect', 'useMemo', 'useCallback'],
  message:
    'Compute during render, act in the event handler, or read with SWR or useSyncExternalStore; the React Compiler memoizes (see AGENTS.md).',
};
const bannedReactProperties = ['useEffect', 'useLayoutEffect', 'useMemo', 'useCallback'].map(property => ({
  object: 'React',
  property,
  message: bannedHooks.message,
}));

module.exports = defineConfig([
  expoConfig,
  { ignores: ['node_modules/', '.expo/', 'android/', 'ios/', 'dist/', '.agents/', 'expo-env.d.ts'] },
  {
    rules: {
      'no-restricted-imports': ['error', { paths: [bannedHooks] }],
      'no-restricted-properties': ['error', ...bannedReactProperties],
    },
  },
  {
    files: ['**/*.ts', '**/*.tsx'],
    rules: {
      '@typescript-eslint/no-explicit-any': 'error',
      '@typescript-eslint/no-unused-vars': ['error', { args: 'none', caughtErrors: 'none', ignoreRestSiblings: true }],
    },
  },
  {
    files: ['.github/scripts/**'],
    rules: { 'expo/no-env-var-destructuring': 'off', 'expo/no-dynamic-env-var': 'off' },
  },
  prettier,
]);
