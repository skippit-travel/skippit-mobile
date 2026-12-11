import type { ReactNode } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import useI18n from '@/i18n/use-i18n';
import { colors, fonts, space } from '@/styles/theme';

type Props = { title: string; description?: string; error?: string; children: ReactNode };

const ListingSection = ({ title, description, error, children }: Props) => {
  const { t } = useI18n();
  return (
    <View style={styles.section}>
      <Text accessibilityRole="header" style={styles.title}>
        {title}
      </Text>
      {description && <Text style={styles.description}>{description}</Text>}
      {children}
      {error !== undefined && <Text style={styles.error}>{t(error)}</Text>}
    </View>
  );
};

export default ListingSection;

const styles = StyleSheet.create({
  section: { gap: space(3), paddingBottom: space(8) },
  title: { fontFamily: fonts.display, fontSize: 20, letterSpacing: -0.3, color: colors.ink },
  description: { fontFamily: fonts.sans, fontSize: 15, lineHeight: 22, color: colors.muted },
  error: { fontFamily: fonts.sans, fontSize: 14, color: colors.danger },
});
