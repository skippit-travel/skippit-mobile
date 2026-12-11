import { ActivityIndicator, StyleSheet } from 'react-native';
import { Redirect, Stack, usePathname } from 'expo-router';
import { useAuthenticated } from '@/auth/auth-store';
import { stackOptions } from '@/styles/navigation';
import { colors } from '@/styles/theme';

export const unstable_settings = { anchor: '(tabs)' };

export default function BusinessLayout() {
  const { initialized, isAuthenticated, authorities } = useAuthenticated();
  const pathname = usePathname();
  if (!initialized) return <ActivityIndicator color={colors.primary} style={styles.loading} />;
  if (!isAuthenticated) return <Redirect href={{ pathname: '/auth/login', params: { redirect: pathname } }} withAnchor />;
  if (!authorities.includes('BUSINESS_AUTHORITY')) return <Redirect href="/profile" />;
  return (
    <Stack screenOptions={stackOptions}>
      <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
    </Stack>
  );
}

const styles = StyleSheet.create({ loading: { flex: 1 } });
