import Link from "next/link";
import { getDict, type Lang } from "@/lib/i18n";
import Correo from "./Correo";
import Shell from "./Shell";

/** Soporte (URL de soporte de App Store Connect): correo y preguntas frecuentes. */
export default function SupportPage({ lang }: { lang: Lang }) {
  const t = getDict(lang);
  const S = t.support;
  return (
    <Shell lang={lang}>
      <div className="wrap page-plain">
        <article className="card">
          <h1>{S.title}</h1>
          <p>{S.write} <Correo t={t} /></p>
          {S.faq.map((f) => (
            <section key={f.q}>
              <h2>{f.q}</h2>
              <p>{f.a}</p>
            </section>
          ))}
          <p style={{ marginTop: 32 }}>
            <Link href={`/${lang}`} className="btn btn-line">{t.legal.back}</Link>
          </p>
        </article>
      </div>
    </Shell>
  );
}
