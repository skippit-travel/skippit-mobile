import { colors, fonts } from '@/styles/theme';

export const stackOptions = {
  title: '',
  headerShadowVisible: false,
  headerTintColor: colors.ink,
  headerTitleStyle: { fontFamily: fonts.display },
  contentStyle: { backgroundColor: colors.white },
};

export const tabsOptions = {
  tabBarActiveTintColor: colors.primary,
  tabBarInactiveTintColor: colors.muted,
  tabBarLabelStyle: { fontFamily: fonts.sansSemiBold },
  headerTitleStyle: { fontFamily: fonts.display, color: colors.ink },
  headerShadowVisible: false,
  sceneStyle: { backgroundColor: colors.white },
};
