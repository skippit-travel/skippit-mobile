import { router, type Href } from 'expo-router';

export function leaveAuth(redirect?: string) {
  if (redirect && /^\/(?!\/)/.test(redirect)) router.dismissTo(redirect as Href);
  else router.dismissAll();
}
