import { Tabs } from 'expo-router';
import { CircleUser, Compass, MessageCircle, Sailboat } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { tabsOptions } from '@/styles/navigation';

export default function TabsLayout() {
  const { t } = useI18n();
  return (
    <Tabs screenOptions={tabsOptions}>
      <Tabs.Screen
        name="index"
        options={{ title: t('app.tab.explore'), tabBarIcon: ({ color, size }) => <Compass color={color} size={size} /> }}
      />
      <Tabs.Screen
        name="trips"
        options={{ title: t('header.user.menu.trips'), tabBarIcon: ({ color, size }) => <Sailboat color={color} size={size} /> }}
      />
      <Tabs.Screen
        name="messages"
        options={{ title: t('header.user.menu.messages'), tabBarIcon: ({ color, size }) => <MessageCircle color={color} size={size} /> }}
      />
      <Tabs.Screen
        name="profile"
        options={{ title: t('app.tab.profile'), tabBarIcon: ({ color, size }) => <CircleUser color={color} size={size} /> }}
      />
    </Tabs>
  );
}
