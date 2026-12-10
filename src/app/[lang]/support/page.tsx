import type { Metadata } from "next";
import SupportPage from "@/components/SupportPage";
import { getDict, isLang, type Lang } from "@/lib/i18n";

// /es/soporte y /en/support. La otra combinación también se genera (exportación estática) y muestra el mismo contenido.
type Props = { params: Promise<{ lang: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { lang } = await params;
  return { title: getDict(isLang(lang) ? lang : "es").support.title };
}

export default async function Page({ params }: Props) {
  const { lang: l } = await params;
  const lang: Lang = isLang(l) ? l : "es";
  return <SupportPage lang={lang} />;
}
