const skipper = (id: string) => `/api/business/listings/skippers/${id}`;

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

  settingsPayouts: '/api/settings/payouts',

  companies: '/api/companies',
  company: (id: number | string) => `/api/companies/${id}`,
  companyLogo: (id?: number) => (id ? `/api/companies/${id}/logo` : '/api/companies/logo'),

  businessSkippers: '/api/business/listings/skippers',
  businessSkipper: skipper,
  businessSkipperStatus: (id: string) => `${skipper(id)}/status`,
  businessSkipperBio: (id: string) => `${skipper(id)}/bio`,
  businessSkipperLanguages: (id: string) => `${skipper(id)}/languages`,
  businessSkipperRegions: (id: string) => `${skipper(id)}/regions`,
  businessSkipperPhone: (id: string) => `${skipper(id)}/phone`,
  businessSkipperBirth: (id: string) => `${skipper(id)}/birth`,
  businessSkipperQualifications: (id: string) => `${skipper(id)}/qualifications`,
  businessSkipperQualification: (id: string, qualificationId: number) => `${skipper(id)}/qualifications/${qualificationId}`,
  businessSkipperAvailability: (id: string) => `${skipper(id)}/availability`,
  businessSkipperAvailabilityDates: (id: string) => `${skipper(id)}/availability/dates`,
  businessBookings: '/api/business/bookings',
  businessBooking: (id: string) => `/api/business/bookings/${id}`,

  commons: '/api/commons',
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
  bookingApprove: (id: string) => `/api/bookings/${id}/approve`,
  bookingReject: (id: string) => `/api/bookings/${id}/reject`,
  bookingCancel: (id: string) => `/api/bookings/${id}/cancel`,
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
