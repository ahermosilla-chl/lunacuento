"use client";

import { useState } from "react";
import type { Dict } from "@/lib/i18n";
import { APP_STORE_URL, isPlaceholder } from "@/lib/stores";

const Apple = () => (
  <svg width="26" height="26" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" focusable="false">
    <path d="M16.4 12.6c0-2.4 2-3.6 2.1-3.7-1.1-1.7-2.9-1.9-3.5-1.9-1.5-.2-2.9.9-3.7.9-.8 0-1.9-.9-3.2-.8-1.6 0-3.1 1-4 2.4-1.7 3-.4 7.3 1.2 9.7.8 1.2 1.8 2.5 3 2.4 1.2 0 1.7-.8 3.1-.8 1.5 0 1.9.8 3.2.8 1.3 0 2.1-1.2 2.9-2.4.9-1.3 1.3-2.6 1.3-2.7 0 0-2.4-.9-2.4-3.9zM14 5.5c.7-.8 1.1-1.9 1-3-1 0-2.1.7-2.8 1.5-.6.7-1.2 1.8-1 2.9 1 .1 2.1-.6 2.8-1.4z" />
  </svg>
);

/**
 * Botón de descarga de la App Store (la app es solo para iPhone y iPad). Mientras la URL sea un marcador,
 * no navegan: muestran un aviso de "muy pronto".
 */
export default function StoreButtons({ t, tone = "dark" }: { t: Dict; tone?: "dark" | "light" }) {
  const [note, setNote] = useState("");
  const items = [
    { url: APP_STORE_URL, Icon: Apple, ...t.plans.appStore },
  ];
  return (
    <div className="stores-wrap">
      <div className={`stores ${tone}`}>
        {items.map(({ url, Icon, small, big }) => (
          <a
            key={big}
            className="store-btn"
            href={isPlaceholder(url) ? "#planes" : url}
            target={isPlaceholder(url) ? undefined : "_blank"}
            rel={isPlaceholder(url) ? undefined : "noopener noreferrer"}
            onClick={(e) => {
              if (isPlaceholder(url)) {
                e.preventDefault();
                setNote(t.plans.soon);
              }
            }}
          >
            <Icon />
            <span><small>{small}</small><b>{big}</b></span>
          </a>
        ))}
      </div>
      <p className="stores-note" role="status" aria-live="polite">{note}</p>
    </div>
  );
}
