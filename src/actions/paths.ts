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
  availability: '/api/availability',
  availabilityCheck: (id: string) => `/api/availability/check/${id}`,
};
