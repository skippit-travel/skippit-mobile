export const paths = {
  authToken: '/authentication/token',
  authRefresh: '/authentication/refresh',
  authRevoke: '/authentication/revoke',
  authRegister: '/authentication/register',
  authConfirm: '/authentication/confirm',
  authForgot: '/authentication/forgot',

  settingsPersonal: '/api/settings/personal',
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

  braintreeClientToken: '/api/payments/braintree/client_token',
  braintreeCheckout: '/api/payments/braintree/checkout',
};
