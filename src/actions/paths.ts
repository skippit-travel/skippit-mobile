export const paths = {
  authToken: '/authentication/token',
  authRefresh: '/authentication/refresh',
  authRevoke: '/authentication/revoke',
  authRegister: '/authentication/register',
  authConfirm: '/authentication/confirm',
  authForgot: '/authentication/forgot',
  authGoogleIdToken: '/authentication/google/id-token',
  authFacebookIdToken: '/authentication/facebook/id-token',
  authFacebookLogin: '/authentication/facebook/login',
  authAppleIdToken: '/authentication/apple/id-token',

  users: '/api/users',
  media: '/api/media',
  mediaFile: (id?: number) => `/api/media/${id}`,

  settingsImage: '/api/settings/image',
  settingsPersonal: '/api/settings/personal',
  settingsPersonalName: '/api/settings/personal/name',
  settingsPersonalEmail: '/api/settings/personal/email',
  settingsPersonalPassword: '/api/settings/personal/password',

  commonsLocations: '/api/commons/locations',
  commonsLanguages: '/api/commons/languages',

  searchCrew: '/api/search/crew',
  searchYachts: '/api/search/yachts',
  productCrew: (id: string) => `/api/product/crew/${id}`,
  productYacht: (id: string) => `/api/product/yachts/${id}`,
  productCrewMeInfo: (id: string) => `/api/product/crew/${id}/me-info`,
  availability: '/api/availability',
  availabilityCheck: (id: string) => `/api/availability/check/${id}`,

  bookings: '/api/bookings',
  bookingsOverview: '/api/bookings/overview',
  booking: (id: string) => `/api/bookings/${id}`,
  userBookings: '/api/user/bookings',

  conversations: '/api/conversations',
  conversation: (id: string) => `/api/conversations/${id}`,
  conversationRead: (id: string) => `/api/conversations/${id}/read`,
  conversationMessages: (id: string) => `/api/conversations/${id}/messages`,
  chatNative: '/chat/native',
  chatTopic: (id: string) => `/topic/conversations/${id}/messages`,
  chatUpdatesTopic: (id: string) => `/topic/conversations/${id}/messages/updates`,
  chatSend: (id: string) => `/app/chat/${id}`,

  pushDevices: '/api/push-devices',

  braintreeClientToken: '/api/payments/braintree/client_token',
  braintreeCheckout: '/api/payments/braintree/checkout',
};
