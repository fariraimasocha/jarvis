import { defineConfig } from "cf/config";

// Static files only: no Worker code. `vite build` prerenders the page into ./dist/client,
// and `cf deploy ./dist/client` publishes that folder.
export default defineConfig({
  worker: {
    name: "jarvis-site",
    compatibilityDate: "2026-12-01",
    domains: ["jarvis.fariraimasocha.co.zw"],
    assets: { notFoundHandling: "404-page" },
  },
});
