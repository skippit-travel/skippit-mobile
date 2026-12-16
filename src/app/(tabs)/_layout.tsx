import { Image, StyleSheet, Text, View } from 'react-native';
import { Tabs } from 'expo-router';
import { CircleUser, Compass, MessageCircle, Sailboat } from 'lucide-react-native';
import useI18n from '@/i18n/use-i18n';
import { tabsOptions } from '@/styles/navigation';
import { colors, fonts, space } from '@/styles/theme';

function ExploreTitle({ children }: { children: string }) {
  return (
    <View style={styles.brand}>
      <Image source={require('@/assets/images/splash-icon.png')} style={styles.whale} />
      <Text accessibilityRole="header" style={styles.title}>
        {children}
      </Text>
    </View>
  );
}

export default function TabsLayout() {
  const { t } = useI18n();
  return (
    <Tabs screenOptions={tabsOptions}>
      <Tabs.Screen
        name="index"
        options={{
          title: t('app.tab.explore'),
          headerTitle: ExploreTitle,
          headerTitleAlign: 'left',
          tabBarIcon: ({ color, size }) => <Compass color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="trips"
        options={{
          title: t('header.user.menu.trips'),
          headerTitleStyle: styles.title,
          headerTitleAlign: 'left',
          tabBarIcon: ({ color, size }) => <Sailboat color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="messages"
        options={{
          title: t('header.user.menu.messages'),
          headerTitleStyle: styles.title,
          headerTitleAlign: 'left',
          tabBarIcon: ({ color, size }) => <MessageCircle color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="profile"
        options={{ title: t('app.tab.profile'), tabBarIcon: ({ color, size }) => <CircleUser color={color} size={size} /> }}
      />
    </Tabs>
  );
}

const styles = StyleSheet.create({
  brand: { flexDirection: 'row', gap: space(2.5), alignItems: 'center' },
  whale: { width: 32, height: 25, resizeMode: 'contain' },
  title: { fontFamily: fonts.display, color: colors.ink, fontSize: 25, letterSpacing: -0.5 },
});
