import Link from "next/link";
import { coverInk } from "@/lib/art";
import type { Dict, Lang } from "@/lib/i18n";
import type { Story } from "@/lib/stories";
import CoverArt from "./CoverArt";
import { IconClose } from "./icons";
import StoreButtons from "./StoreButtons";

/**
 * Cuento que no es de muestra: la web no lo cobra ni lo bloquea con candado; invita a leerlo en la app
 * (pago único en la App Store). Sin precio dinámico, sin compra, sin restaurar.
 */
export default function EnLaApp({ lang, t, story }: { lang: Lang; t: Dict; story: Story }) {
  const A = t.enApp;
  return (
    <main id="contenido" className="paywall">
      <div className="pw-top">
        <Link href={`/${lang}/cuentos`} className="round" aria-label={A.back}><IconClose size={22} /></Link>
      </div>
      <div className="pw-body">
        <div className="pw-cover" aria-hidden="true">
          <div className="bk" style={{ "--c": story.color, "--bk-ink": coverInk(story.color) } as React.CSSProperties}>
            <span className="bk-art"><CoverArt story={story} /></span>
            <span className="bk-ttl">
              <b>{story.title[lang]}</b>
              <small>{story.age} {t.shelf.ages}</small>
            </span>
          </div>
        </div>
        <div className="pw-copy">
          <h1>{A.title}</h1>
          <p className="pw-for">{A.text}</p>
          <p className="pw-price">{A.price} <small>{A.once}</small></p>
          <StoreButtons t={t} />
          <Link href={`/${lang}/cuentos`} className="btn btn-line btn-block">{A.pick}</Link>
        </div>
      </div>
    </main>
  );
}
