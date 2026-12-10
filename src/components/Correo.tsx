import type { Dict } from "@/lib/i18n";
import { isEmailPlaceholder, SUPPORT_EMAIL } from "@/lib/contacto";
import { ExternalLink } from "./ParentalGate";

/** Correo de soporte. En la app nativa, el enlace pasa por el portón para adultos. */
export default function Correo({ t }: { t: Dict }) {
  if (isEmailPlaceholder(SUPPORT_EMAIL)) return <strong>{SUPPORT_EMAIL}</strong>;
  return <ExternalLink t={t} href={`mailto:${SUPPORT_EMAIL}`}><strong>{SUPPORT_EMAIL}</strong></ExternalLink>;
}
