import { Pressable, StyleSheet, Text } from 'react-native';
import { AppleAuthenticationButton, AppleAuthenticationButtonStyle, AppleAuthenticationButtonType } from 'expo-apple-authentication';
import { isAppleSdkUsed, providerNames, type SocialProvider } from '@/auth/social-login';
import SocialIcon from '@/components/auth/social-icon';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, radius, space } from '@/styles/theme';

type Props = { provider: SocialProvider; onPress: () => void; disabled: boolean };

const SocialButton = ({ provider, onPress, disabled }: Props) => {
  const { t } = useI18n();
  if (provider === 'apple' && isAppleSdkUsed) {
    return (
      <AppleAuthenticationButton
        buttonType={AppleAuthenticationButtonType.CONTINUE}
        buttonStyle={AppleAuthenticationButtonStyle.WHITE_OUTLINE}
        cornerRadius={radius.control}
        onPress={() => !disabled && onPress()}
        style={styles.appleButton}
      />
    );
  }
  const label = t('app.auth.social.continue', { provider: providerNames[provider] });
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [styles.button, pressed && styles.pressed, disabled && styles.disabled]}
    >
      <SocialIcon provider={provider} />
      <Text style={styles.label}>{label}</Text>
    </Pressable>
  );
};

export default SocialButton;

const styles = StyleSheet.create({
  button: {
    height: 48,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: space(3),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.control,
    backgroundColor: colors.white,
  },
  pressed: { backgroundColor: colors.tint },
  disabled: { opacity: 0.6 },
  label: { fontFamily: fonts.sansSemiBold, fontSize: 16, color: colors.ink },
  appleButton: { height: 48 },
});
