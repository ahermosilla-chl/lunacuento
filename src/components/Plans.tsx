import type { Dict } from "@/lib/i18n";
import { IconCheck } from "./icons";
import StoreButtons from "./StoreButtons";

/**
 * La app en la web vitrina: una sola tarjeta, "Gratis para empezar · Lunacuento completo US$4,99, pago único".
 * La web no cobra nada.
 */
export default function Plans({ t }: { t: Dict }) {
  const A = t.plans.app;
  return (
    <section id="planes" className="section" aria-labelledby="plans-title">
      <div className="wrap">
        <h2 id="plans-title" className="section-title">{t.plans.title}</h2>
        <div className="plans single">
          <div className="plan main">
            <p className="plan-free">{A.free}</p>
            <h3>{A.name}</h3>
            <p className="price">{A.price} <small>{A.per}</small></p>
            <ul>{A.feat.map((f) => <li key={f}><IconCheck /> <span>{f}</span></li>)}</ul>
            <div className="actions">
              <div className="web-only"><StoreButtons t={t} /></div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
