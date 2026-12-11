import type { ConfigContext, ExpoConfig } from 'expo/config';
import { withEntitlementsPlist, type ConfigPlugin } from 'expo/config-plugins';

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
const stubSocialPath = process.env.SKIPPIT_STUB_SOCIAL_PATH || undefined;
if (stubPushToken && environment !== 'local') throw new Error('SKIPPIT_STUB_PUSH_TOKEN is for the local environment only');
if (stubSocialPath && environment !== 'local') throw new Error('SKIPPIT_STUB_SOCIAL_PATH is for the local environment only');

const googleWebClientId = process.env.GOOGLE_WEB_CLIENT_ID || undefined;
const googleIosClientId = process.env.GOOGLE_IOS_CLIENT_ID || undefined;
const facebookAppId = process.env.FACEBOOK_APP_ID || undefined;
const facebookClientToken = process.env.FACEBOOK_CLIENT_TOKEN || undefined;
const facebookEnabled = facebookAppId !== undefined && facebookClientToken !== undefined;
const appleSignInEnabled = process.env.APPLE_SIGN_IN_ENABLED === 'true';

const facebookAdPermissions = [
  'com.google.android.gms.permission.AD_ID',
  'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
  'android.permission.ACCESS_ADSERVICES_AD_ID',
  'android.permission.ACCESS_ADSERVICES_CUSTOM_AUDIENCE',
  'android.permission.ACCESS_ADSERVICES_TOPICS',
];

const GOOGLE_CLIENT_ID_SUFFIX = '.apps.googleusercontent.com';

type Plugins = NonNullable<ExpoConfig['plugins']>;
const socialPlugins: Plugins = [];
if (googleIosClientId) {
  const iosUrlScheme = `com.googleusercontent.apps.${googleIosClientId.replace(GOOGLE_CLIENT_ID_SUFFIX, '')}`;
  socialPlugins.push(['@react-native-google-signin/google-signin', { iosUrlScheme }]);
}
if (facebookEnabled) {
  socialPlugins.push([
    'react-native-fbsdk-next',
    { appID: facebookAppId, clientToken: facebookClientToken, displayName: 'Skippit', scheme: `fb${facebookAppId}` },
  ]);
}

// Expo applies expo-apple-authentication's plugin by itself, also when the app ID has no Sign in with Apple
const withoutAppleSignIn: ConfigPlugin = config =>
  withEntitlementsPlist(config, entitlements => {
    delete entitlements.modResults['com.apple.developer.applesignin'];
    return entitlements;
  });

const appConfig = ({ config }: ConfigContext): ExpoConfig => ({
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
    usesAppleSignIn: appleSignInEnabled,
  },
  android: {
    package: 'gr.skippit.app',
    googleServicesFile,
    blockedPermissions: facebookAdPermissions,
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
    [
      'expo-image-picker',
      {
        photosPermission: 'Skippit uses your photos so you can choose a profile photo.',
        cameraPermission: 'Skippit uses the camera so you can take a profile photo.',
        microphonePermission: false,
      },
    ],
    ...socialPlugins,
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
    stubSocialPath,
    googleWebClientId,
    googleIosClientId,
    facebookEnabled,
    appleSignInEnabled,
    eas: { projectId: easProjectId },
  },
});

export default (context: ConfigContext) => (appleSignInEnabled ? appConfig(context) : withoutAppleSignIn(appConfig(context)));
