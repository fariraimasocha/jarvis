import { defineConfig } from "vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";

// The site is one page with no server logic, so it is prerendered to plain files at build time
// and deployed as static assets (see cloudflare.config.ts).
export default defineConfig({
  server: { port: Number(process.env.KOREV_PORT) || 3000 },
  plugins: [
    tanstackStart({
      pages: [{ path: "/" }],
      prerender: { enabled: true, crawlLinks: false, autoSubfolderIndex: true, failOnError: true },
    }),
    viteReact(),
  ],
});
