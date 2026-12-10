import { Platform } from 'react-native';
import * as AppleAuthentication from 'expo-apple-authentication';
import { GoogleSignin } from '@react-native-google-signin/google-signin';
import api from '@/actions/api';
import { backendFetch } from '@/actions/backend-client';
import { paths } from '@/actions/paths';
import { config } from '@/utils/config';

export type SocialProvider = 'google' | 'facebook' | 'apple';
export const providerNames: Record<SocialProvider, string> = { google: 'Google', facebook: 'Facebook', apple: 'Apple' };

type Credential = { idToken: string; firstName?: string; lastName?: string } | { fbAccessToken: string };

const isIos = Platform.OS === 'ios';
export const isAppleSdkUsed = isIos && !config.stubSocialPath;

const configured: Record<SocialProvider, boolean> = {
  google: Boolean(isIos ? config.googleIosClientId : config.googleWebClientId),
  facebook: config.facebookEnabled,
  apple: isIos && config.appleSignInEnabled,
};

const providers: SocialProvider[] = ['google', 'facebook', 'apple'];
export const socialProviders = config.stubSocialPath ? providers : providers.filter(provider => configured[provider]);

async function signInWithGoogle(): Promise<Credential | null> {
  GoogleSignin.configure({ webClientId: config.googleWebClientId, iosClientId: config.googleIosClientId });
  await GoogleSignin.hasPlayServices({ showPlayServicesUpdateDialog: true });
  await GoogleSignin.signOut();
  const response = await GoogleSignin.signIn();
  if (response.type === 'cancelled') return null;
  if (!response.data.idToken) throw new Error('Google sent no ID token');
  return { idToken: response.data.idToken };
}

async function signInWithFacebook(): Promise<Credential | null> {
  const { AccessToken, AuthenticationToken, LoginManager, Settings } = await import('react-native-fbsdk-next');
  Settings.initializeSDK();
  LoginManager.logOut();
  const { isCancelled } = await LoginManager.logInWithPermissions(['public_profile', 'email'], 'limited');
  if (isCancelled) return null;
  if (isIos) {
    const token = await AuthenticationToken.getAuthenticationTokenIOS();
    if (!token) throw new Error('Facebook sent no ID token');
    return { idToken: token.authenticationToken };
  }
  const token = await AccessToken.getCurrentAccessToken();
  if (!token) throw new Error('Facebook sent no access token');
  return { fbAccessToken: token.accessToken };
}

async function signInWithApple(): Promise<Credential | null> {
  const { FULL_NAME, EMAIL } = AppleAuthentication.AppleAuthenticationScope;
  try {
    const { identityToken, fullName } = await AppleAuthentication.signInAsync({ requestedScopes: [FULL_NAME, EMAIL] });
    if (!identityToken) throw new Error('Apple sent no ID token');
    return { idToken: identityToken, firstName: fullName?.givenName ?? undefined, lastName: fullName?.familyName ?? undefined };
  } catch (error) {
    if (error instanceof Error && 'code' in error && error.code === 'ERR_REQUEST_CANCELED') return null;
    throw error;
  }
}

const signIns = { google: signInWithGoogle, facebook: signInWithFacebook, apple: signInWithApple };
const idTokenPaths = { google: paths.authGoogleIdToken, facebook: paths.authFacebookIdToken, apple: paths.authAppleIdToken };

function askProvider(provider: SocialProvider) {
  if (config.stubSocialPath) return backendFetch<Credential | null>('GET', `${config.stubSocialPath}/${provider}`);
  return signIns[provider]();
}

export async function socialLogin(provider: SocialProvider, roles: string[]) {
  const credential = await askProvider(provider);
  if (!credential) return false;
  const path = 'fbAccessToken' in credential ? paths.authFacebookLogin : idTokenPaths[provider];
  await api.post(path, { ...credential, roles });
  return true;
}
