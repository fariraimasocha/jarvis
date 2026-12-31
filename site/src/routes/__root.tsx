import type { ReactNode } from "react";
import { HeadContent, Outlet, Scripts, createRootRoute } from "@tanstack/react-router";
import css from "../styles.css?url";

const SITE = "https://jarvis.fariraimasocha.co.zw/";
const TITLE = "Jarvis: private, offline dictation for Mac";
const ABOUT = "Tap a key, talk, and your words appear wherever your cursor is. Jarvis turns speech into text on your Mac, with no account and no cloud. Free and open source.";

const APP = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Jarvis",
  applicationCategory: "UtilitiesApplication",
  operatingSystem: "macOS 14.2 or later",
  description: "Private, offline dictation for Apple silicon Macs.",
  url: SITE,
  downloadUrl: `${SITE}download/Jarvis.dmg`,
  license: "https://github.com/fariraimasocha/jarvis/blob/main/LICENSE",
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
  author: { "@type": "Person", name: "Farirai Masocha" },
};

// Runs before anything paints: send plain http to https, and mark the page as scripted so entrances can start hidden.
const FIRST = `if(location.protocol==="http:"&&location.hostname.endsWith(".co.zw"))location.replace("https:"+location.href.slice(5));document.documentElement.classList.add("js")`;

export const Route = createRootRoute({
  head: () => ({
    meta: [
      { charSet: "utf-8" },
      { name: "viewport", content: "width=device-width, initial-scale=1, viewport-fit=cover" },
      { title: TITLE },
      { name: "description", content: ABOUT },
      { name: "theme-color", content: "#ffffff" },
      { property: "og:type", content: "website" },
      { property: "og:site_name", content: "Jarvis" },
      { property: "og:title", content: "Your voice, typed." },
      { property: "og:description", content: "Private, offline dictation for Mac. Tap a key, talk, and the text appears wherever your cursor is. Free and open source." },
      { property: "og:url", content: SITE },
      { property: "og:image", content: `${SITE}assets/og.jpg` },
      { property: "og:image:width", content: "1200" },
      { property: "og:image:height", content: "630" },
      { property: "og:image:alt", content: "Your voice, typed. Jarvis, offline dictation for Mac." },
      { name: "twitter:card", content: "summary_large_image" },
    ],
    links: [
      { rel: "canonical", href: SITE },
      { rel: "icon", type: "image/png", href: "/assets/favicon.png" },
      { rel: "apple-touch-icon", href: "/assets/apple-touch-icon.png" },
      { rel: "preload", href: "/assets/newsreader-italic.woff2", as: "font", type: "font/woff2", crossOrigin: "anonymous" },
      { rel: "preload", href: "/assets/onest.woff2", as: "font", type: "font/woff2", crossOrigin: "anonymous" },
      { rel: "stylesheet", href: css },
    ],
    scripts: [{ type: "application/ld+json", children: JSON.stringify(APP) }],
  }),
  component: () => (
    <Shell>
      <Outlet />
    </Shell>
  ),
});

function Shell({ children }: { children: ReactNode }) {
  return (
    // The first script adds a class to <html> before React starts, so the attribute differs on purpose.
    <html lang="en" suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: FIRST }} />
        <HeadContent />
        <script defer data-website-id="095u58311n0q5a2k" src="https://analyitika.farirai.workers.dev/js/script.js" />
      </head>
      <body>
        {children}
        <noscript>
          <style dangerouslySetInnerHTML={{ __html: ".in,.reveal,.stagger>*{opacity:1!important;transform:none!important;filter:none!important}" }} />
        </noscript>
        <Scripts />
      </body>
    </html>
  );
}
