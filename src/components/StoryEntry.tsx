"use client";

import type { Dict, Lang } from "@/lib/i18n";
import type { Story } from "@/lib/stories";
import EnLaApp from "./EnLaApp";
import Reader from "./Reader";

/** Cuento de muestra -> lector completo. El resto se lee en la app: invitación a la App Store (la web no cobra). */
export default function StoryEntry({ lang, t, story }: { lang: Lang; t: Dict; story: Story }) {
  if (story.premium) return <EnLaApp lang={lang} t={t} story={story} />;
  return <Reader lang={lang} t={t} story={story} />;
}
