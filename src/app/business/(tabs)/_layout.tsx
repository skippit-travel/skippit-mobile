import { Pressable, StyleSheet } from 'react-native';
import { router, Tabs } from 'expo-router';
import { ArrowLeft, CalendarCheck, List, MessageCircle, Settings } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { tabsOptions } from '@/styles/navigation';
import { colors, fonts, space } from '@/styles/theme';

const LeaveButton = () => {
  const { t } = useI18n();
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={t('app.business.leave')}
      hitSlop={12}
      onPress={() => router.dismissTo('/profile')}
      style={styles.leave}
    >
      <ArrowLeft size={24} color={colors.ink} />
    </Pressable>
  );
};

export default function BusinessTabsLayout() {
  const { t } = useI18n();
  return (
    <Tabs screenOptions={{ ...tabsOptions, headerLeft: () => <LeaveButton /> }}>
      <Tabs.Screen
        name="index"
        options={{
          title: t('BusinessDashboard.title'),
          headerTitleStyle: styles.title,
          headerTitleAlign: 'left',
          tabBarLabel: t('header.user.menu.dashboard'),
          tabBarIcon: ({ color, size }) => <CalendarCheck color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="messages"
        options={{ title: t('header.user.menu.messages'), tabBarIcon: ({ color, size }) => <MessageCircle color={color} size={size} /> }}
      />
      <Tabs.Screen
        name="listings"
        options={{ title: t('business.listings.title'), tabBarIcon: ({ color, size }) => <List color={color} size={size} /> }}
      />
      <Tabs.Screen
        name="settings"
        options={{ title: t('settings.title'), tabBarIcon: ({ color, size }) => <Settings color={color} size={size} /> }}
      />
    </Tabs>
  );
}

const styles = StyleSheet.create({
  title: { fontFamily: fonts.display, fontSize: 23, letterSpacing: -0.5, color: colors.ink },
  leave: { paddingHorizontal: space(4) },
});
