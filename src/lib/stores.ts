/**
 * Enlace a la App Store. Reemplazar el marcador por la URL real al publicar la app.
 * Mientras sea un marcador ("[...]"), el botón muestra un aviso de "muy pronto" en vez de navegar.
 */
export const APP_STORE_URL = "[APP_STORE_URL]";

export const isPlaceholder = (url: string) => url.startsWith("[");
