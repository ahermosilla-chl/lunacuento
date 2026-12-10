import Link from "next/link";
import type { Dict, Lang } from "@/lib/i18n";

export default function SiteFooter({ lang, t }: { lang: Lang; t: Dict }) {
  return (
    <footer className="site-footer">
      <div className="wrap">
        <span>{t.footer.rights}</span>
        <nav aria-label={`${t.footer.privacy} · ${t.footer.terms} · ${t.footer.support}`}>
          <Link href={`/${lang}/privacidad`}>{t.footer.privacy}</Link>
          <Link href={`/${lang}/terminos`}>{t.footer.terms}</Link>
          <Link href={`/${lang}/${t.support.path}`}>{t.footer.support}</Link>
        </nav>
      </div>
    </footer>
  );
}
