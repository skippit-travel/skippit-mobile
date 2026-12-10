import type { ConfigContext, ExpoConfig } from 'expo/config';

const environments = {
  local: { apiUrl: process.env.SKIPPIT_API_URL || 'http://localhost:8080', webUrl: 'http://localhost:3000' },
  staging: { apiUrl: 'https://stg.skippit.gr', webUrl: 'https://stg.skippit.gr' },
  production: { apiUrl: 'https://api.skippit.gr', webUrl: 'https://skippit.gr' },
};

type Environment = keyof typeof environments;

function readEnvironment(value = 'local'): Environment {
  if (value in environments) return value as Environment;
  throw new Error(`SKIPPIT_ENV must be one of ${Object.keys(environments).join(', ')}, got "${value}"`);
}

const environment = readEnvironment(process.env.SKIPPIT_ENV);
const googleMapsAndroidApiKey = process.env.GOOGLE_MAPS_ANDROID_API_KEY ?? '';
const easProjectId = process.env.EAS_PROJECT_ID || undefined;
const googleServicesFile = process.env.GOOGLE_SERVICES_JSON || undefined;
const stubPushToken = process.env.SKIPPIT_STUB_PUSH_TOKEN || undefined;
if (stubPushToken && environment !== 'local') throw new Error('SKIPPIT_STUB_PUSH_TOKEN is for the local environment only');

export default ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: 'Skippit',
  slug: 'skippit',
  version: '0.1.0',
  scheme: 'skippit',
  orientation: 'portrait',
  userInterfaceStyle: 'light',
  icon: './assets/images/icon.png',
  ios: {
    bundleIdentifier: 'gr.skippit.app',
  },
  android: {
    package: 'gr.skippit.app',
    googleServicesFile,
    adaptiveIcon: {
      foregroundImage: './assets/images/android-icon-foreground.png',
      monochromeImage: './assets/images/android-icon-monochrome.png',
      backgroundColor: '#ffffff',
    },
  },
  plugins: [
    'expo-router',
    'expo-secure-store',
    ['expo-notifications', { icon: './assets/images/notification-icon.png', color: '#cc3604' }],
    ['react-native-maps', { androidGoogleMapsApiKey: googleMapsAndroidApiKey }],
    ['expo-splash-screen', { image: './assets/images/splash-icon.png', imageWidth: 120, backgroundColor: '#ffffff' }],
  ],
  experiments: {
    typedRoutes: true,
    reactCompiler: true,
  },
  extra: {
    environment,
    ...environments[environment],
    androidMapsEnabled: googleMapsAndroidApiKey !== '',
    androidPushEnabled: googleServicesFile !== undefined,
    stubPushToken,
    eas: { projectId: easProjectId },
  },
});
