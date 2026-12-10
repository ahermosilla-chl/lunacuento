/**
 * Correo de soporte. Reemplazar el marcador por el correo real antes de enviar la app a revisión.
 * Mientras sea un marcador ("[...]"), se muestra como texto, sin enlace mailto.
 */
export const SUPPORT_EMAIL = "alvaro.duemis@gmail.com";

export const isEmailPlaceholder = (email: string) => email.startsWith("[");
