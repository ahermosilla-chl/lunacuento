import type { Dict } from "@/lib/i18n";

/** Saludo fijo del inicio móvil: "¡Hola!" y la pregunta "¿Qué hacemos hoy?". No pide ni guarda ningún nombre. */
export default function Greeting({ t }: { t: Dict }) {
  return (
    <div className="greet">
      <h1 className="greet-hi">{t.mobile.hi}</h1>
      <p className="greet-sub">{t.quick.label}</p>
    </div>
  );
}
