import { AndroidConfig, withAndroidManifest, withEntitlementsPlist, withGradleProperties, type ConfigPlugin } from 'expo/config-plugins';

// Expo applies expo-apple-authentication's plugin by itself, also when the app ID has no Sign in with Apple
export const withoutAppleSignIn: ConfigPlugin = config =>
  withEntitlementsPlist(config, entitlements => {
    delete entitlements.modResults['com.apple.developer.applesignin'];
    return entitlements;
  });

// a release build refuses plain HTTP, which the local backend speaks
export const withPlainHttp: ConfigPlugin = config =>
  withAndroidManifest(config, manifest => {
    AndroidConfig.Manifest.getMainApplicationOrThrow(manifest.modResults).$['android:usesCleartextTraffic'] = 'true';
    return manifest;
  });

// WorkManager's shrinking rules predate the Android build's strict mode: with it, a release build crashes as it starts
export const withLenientShrinking: ConfigPlugin = config =>
  withGradleProperties(config, properties => {
    properties.modResults.push({ type: 'property', key: 'android.r8.strictFullModeForKeepRules', value: 'false' });
    return properties;
  });
