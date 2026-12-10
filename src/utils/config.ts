import Constants from 'expo-constants';

type AppConfig = {
  environment: 'local' | 'staging' | 'production';
  apiUrl: string;
  webUrl: string;
  androidMapsEnabled: boolean;
  androidPushEnabled: boolean;
  stubPushToken?: string;
  eas: { projectId?: string };
};

function readConfig() {
  const extra = Constants.expoConfig?.extra;
  if (!extra?.apiUrl || !extra.webUrl) throw new Error('app.config.ts must set extra.apiUrl and extra.webUrl');
  return extra as AppConfig;
}

export const config = readConfig();
