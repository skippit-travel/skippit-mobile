import type { ConfigContext, ExpoConfig } from 'expo/config';
import release from './mobile-release.json';
import { withLenientShrinking, withoutAppleSignIn, withPlainHttp } from './plugins/native-project.ts';

const environments = {
  local: { apiUrl: process.env.SKIPPIT_API_URL || 'http://localhost:8080', webUrl: 'http://localhost:3000' },
  staging: { apiUrl: 'https://stg.skippit.gr', webUrl: 'https://stg.skippit.gr' },
  production: { apiUrl: 'https://api.skippit.gr', webUrl: 'https://skippit.gr' },
};

type Environment = keyof typeof environments;

const variants = ['development', 'preview', 'production'];
const variant = process.env.APP_VARIANT || undefined;
if (variant && !variants.includes(variant)) throw new Error(`APP_VARIANT must be one of ${variants.join(', ')}, got "${variant}"`);
const isDevelopmentBuild = variant === 'development';
const isReleaseBuild = variant === 'preview' || variant === 'production';

function readEnvironment(value: string): Environment {
  if (value in environments) return value as Environment;
  throw new Error(`SKIPPIT_ENV must be one of ${Object.keys(environments).join(', ')}, got "${value}"`);
}

const environment = readEnvironment(process.env.SKIPPIT_ENV || (isReleaseBuild ? 'production' : 'local'));
const isLocal = environment === 'local';
const appId = isDevelopmentBuild ? 'gr.skippit.app.dev' : 'gr.skippit.app';
const googleMapsAndroidApiKey = process.env.GOOGLE_MAPS_ANDROID_API_KEY ?? '';
const easProjectId = process.env.EAS_PROJECT_ID || '9d16a504-0e02-4f34-a2d2-2cfe4652d626';
const googleServicesFile = process.env.GOOGLE_SERVICES_JSON || undefined;
const stubPushToken = process.env.SKIPPIT_STUB_PUSH_TOKEN || undefined;
const stubSocialPath = process.env.SKIPPIT_STUB_SOCIAL_PATH || undefined;
if (stubPushToken && !isLocal) throw new Error('SKIPPIT_STUB_PUSH_TOKEN is for the local environment only');
if (stubSocialPath && !isLocal) throw new Error('SKIPPIT_STUB_SOCIAL_PATH is for the local environment only');

const googleWebClientId = process.env.GOOGLE_WEB_CLIENT_ID || undefined;
const googleIosClientId = process.env.GOOGLE_IOS_CLIENT_ID || undefined;
const facebookAppId = process.env.FACEBOOK_APP_ID || undefined;
const facebookClientToken = process.env.FACEBOOK_CLIENT_TOKEN || undefined;
const facebookEnabled = facebookAppId !== undefined && facebookClientToken !== undefined;
const appleSignInEnabled = process.env.APPLE_SIGN_IN_ENABLED === 'true';

const { hostname: webHost } = new URL(environments[environment].webUrl);
const linkedPaths = [
  '/auth/verify/*',
  '/auth/forgot/change',
  '/trips',
  '/trips/*',
  '/messages',
  '/messages/*',
  '/business/bookings/*',
  '/business/messages',
  '/business/messages/*',
  '/profiles/*',
  '/yachts/*',
].flatMap(path => [path, `/el${path}`]);
const androidLinks = linkedPaths.map(path => ({
  scheme: 'https',
  host: webHost,
  ...(path.endsWith('*') ? { pathPrefix: path.slice(0, -1) } : { path }),
}));

const collectedData = [
  'Name',
  'EmailAddress',
  'PhoneNumber',
  'PhysicalAddress',
  'PaymentInfo',
  'PurchaseHistory',
  'EmailsOrTextMessages',
  'PhotosorVideos',
  'OtherUserContent',
  'UserID',
  'DeviceID',
  'OtherDataTypes',
];

const unneededPermissions = [
  'android.permission.SYSTEM_ALERT_WINDOW',
  'android.permission.RECEIVE_BOOT_COMPLETED',
  'android.permission.USE_BIOMETRIC',
  'android.permission.USE_FINGERPRINT',
];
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

const appConfig = ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: isDevelopmentBuild ? 'Skippit Dev' : 'Skippit',
  slug: 'skippit',
  owner: 'thanostourik',
  version: release.version,
  scheme: 'skippit',
  orientation: 'portrait',
  userInterfaceStyle: 'light',
  updates: { enabled: !isLocal, url: `https://u.expo.dev/${easProjectId}` },
  icon: './assets/images/icon.png',
  ios: {
    bundleIdentifier: appId,
    runtimeVersion: release.runtimeVersion.ios,
    usesAppleSignIn: appleSignInEnabled,
    associatedDomains: isLocal ? undefined : [`applinks:${webHost}`],
    config: { usesNonExemptEncryption: false },
    privacyManifests: {
      NSPrivacyTracking: false,
      NSPrivacyCollectedDataTypes: collectedData.map(type => ({
        NSPrivacyCollectedDataType: `NSPrivacyCollectedDataType${type}`,
        NSPrivacyCollectedDataTypeLinked: true,
        NSPrivacyCollectedDataTypeTracking: false,
        NSPrivacyCollectedDataTypePurposes: ['NSPrivacyCollectedDataTypePurposeAppFunctionality'],
      })),
    },
  },
  android: {
    package: appId,
    runtimeVersion: release.runtimeVersion.android,
    googleServicesFile,
    blockedPermissions: [...unneededPermissions, ...facebookAdPermissions],
    intentFilters: isLocal ? undefined : [{ action: 'VIEW', autoVerify: true, category: ['BROWSABLE', 'DEFAULT'], data: androidLinks }],
    adaptiveIcon: {
      foregroundImage: './assets/images/android-icon-foreground.png',
      monochromeImage: './assets/images/android-icon-monochrome.png',
      backgroundColor: '#ffffff',
    },
  },
  plugins: [
    ['expo-router', { sitemap: false }],
    ['expo-dev-client', { addGeneratedScheme: isLocal }],
    ['expo-secure-store', { faceIDPermission: false }],
    ['expo-notifications', { icon: './assets/images/notification-icon.png', color: '#cc3604' }],
    ['react-native-maps', { androidGoogleMapsApiKey: googleMapsAndroidApiKey }],
    [
      'expo-image-picker',
      {
        photosPermission: 'Skippit uses your photos so you can choose a profile photo, or the photos and documents of your listing.',
        cameraPermission: 'Skippit uses the camera so you can take a profile photo, or photos of your listing and its documents.',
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
    // an update is bundled where the Firebase file cannot be read, and must not turn push off in a build that has it
    androidPushEnabled: !isLocal || googleServicesFile !== undefined,
    stubPushToken,
    stubSocialPath,
    googleWebClientId,
    googleIosClientId,
    facebookEnabled,
    appleSignInEnabled,
    eas: { projectId: easProjectId },
  },
});

export default (context: ConfigContext) => {
  const base = withLenientShrinking(appConfig(context));
  const signIn = appleSignInEnabled ? base : withoutAppleSignIn(base);
  return isLocal ? withPlainHttp(signIn) : signIn;
};
