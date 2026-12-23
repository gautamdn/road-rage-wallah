import { defineConfig } from "vite";
import netlify from "@netlify/vite-plugin";

export default defineConfig({
  plugins: [
    netlify({
      // This app has no edge functions. Local edge emulation currently fails
      // when the cached Deno CLI rejects `--allow-scripts`.
      edgeFunctions: { enabled: false },
    }),
  ],
  server: {
    host: true,
    port: 5173,
  },
  preview: {
    host: true,
    port: 4173,
  },
  build: {
    target: "es2022",
    sourcemap: true,
  },
});
