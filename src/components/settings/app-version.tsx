import { Text, StyleSheet } from 'react-native';
import Constants from 'expo-constants';
import { runtimeVersion } from 'expo-updates';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts } from '@/styles/theme';

const version = Constants.expoConfig?.version;
const runtime = __DEV__ ? null : runtimeVersion;

const AppVersion = () => {
  const { t } = useI18n();
  return <Text style={styles.version}>{runtime ? t('app.version.runtime', { version, runtime }) : t('app.version', { version })}</Text>;
};

export default AppVersion;

const styles = StyleSheet.create({
  version: { fontFamily: fonts.sans, fontSize: 14, textAlign: 'center', color: colors.muted },
});
