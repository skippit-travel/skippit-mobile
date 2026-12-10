import { Stack } from 'expo-router';
import { useFonts } from 'expo-font';
import { StatusBar } from 'expo-status-bar';
import { SWRConfig } from 'swr';
import { swrConfig } from '@/actions/swr-config';
import { restoreSession } from '@/auth/auth-store';
import '@/push/notifications';
import { fontAssets } from '@/styles/fonts';
import { colors, fonts } from '@/styles/theme';

restoreSession();

export const unstable_settings = { anchor: '(tabs)' };

export default function RootLayout() {
  const [fontsLoaded, fontError] = useFonts(fontAssets);
  if (!fontsLoaded && !fontError) return null;
  return (
    <SWRConfig value={swrConfig}>
      <StatusBar style="dark" />
      <Stack
        screenOptions={{
          title: '',
          headerShadowVisible: false,
          headerTintColor: colors.ink,
          headerTitleStyle: { fontFamily: fonts.display },
          contentStyle: { backgroundColor: colors.white },
        }}
      >
        <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
      </Stack>
    </SWRConfig>
  );
}
