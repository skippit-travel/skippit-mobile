import { Stack } from 'expo-router';
import { useFonts } from 'expo-font';
import { StatusBar } from 'expo-status-bar';
import { SWRConfig } from 'swr';
import { swrConfig } from '@/actions/swr-config';
import { restoreSession } from '@/auth/auth-store';
import '@/push/notifications';
import { fontAssets } from '@/styles/fonts';
import { stackOptions } from '@/styles/navigation';

restoreSession();

export const unstable_settings = { anchor: '(tabs)' };

export default function RootLayout() {
  const [fontsLoaded, fontError] = useFonts(fontAssets);
  if (!fontsLoaded && !fontError) return null;
  return (
    <SWRConfig value={swrConfig}>
      <StatusBar style="dark" />
      <Stack screenOptions={stackOptions}>
        <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
        <Stack.Screen name="business" options={{ headerShown: false }} />
      </Stack>
    </SWRConfig>
  );
}
