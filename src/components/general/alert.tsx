import { StyleSheet, Text, View } from 'react-native';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = { tone: 'error' | 'success'; messages: string[] };

const Alert = ({ tone, messages }: Props) =>
  messages.length ? (
    <View accessibilityRole="alert" style={[styles.alert, tone === 'error' ? styles.error : styles.success]}>
      {messages.map(message => (
        <Text key={message} style={[styles.text, tone === 'error' && styles.errorText]}>
          {message}
        </Text>
      ))}
    </View>
  ) : null;

export default Alert;

const styles = StyleSheet.create({
  alert: { borderRadius: radius.control, borderWidth: 1, padding: space(3.5), gap: space(1) },
  error: { backgroundColor: colors.dangerTint, borderColor: colors.danger },
  success: { backgroundColor: colors.tint, borderColor: colors.tintStrong },
  text: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.ink },
  errorText: { color: colors.danger },
});
