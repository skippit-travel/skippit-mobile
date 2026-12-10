import PlaceholderScreen from '@/components/layout/placeholder-screen';
import useI18n from '@/i18n/use-i18n';

export default function MessagesScreen() {
  const { t } = useI18n();
  return <PlaceholderScreen title={t('header.user.menu.messages')} />;
}
