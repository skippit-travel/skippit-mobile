import { Alert } from 'react-native';
import { i18n } from '@/i18n/use-i18n';

export function confirm(message: string, action: string, onConfirm: () => void) {
  Alert.alert(message, undefined, [
    { text: i18n.t('settings.cancel'), style: 'cancel' },
    { text: action, onPress: onConfirm },
  ]);
}
