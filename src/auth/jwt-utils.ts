type JwtPayload = { exp: number; authorities: string; jti: string };

function decodeBase64Url(value: string) {
  const binary = atob(value.replace(/-/g, '+').replace(/_/g, '/'));
  return decodeURIComponent(Array.from(binary, char => `%${char.charCodeAt(0).toString(16).padStart(2, '0')}`).join(''));
}

export const decodeJwt = (jwt: string): JwtPayload => JSON.parse(decodeBase64Url(jwt.split('.')[1]));
export const isExpired = (exp: number) => (exp ? Date.now() > exp * 1000 : true);
