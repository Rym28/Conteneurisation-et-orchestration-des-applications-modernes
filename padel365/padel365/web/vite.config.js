import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// En développement (npm run dev), /api est relayé vers l'API locale.
// En conteneur, c'est Nginx qui joue ce rôle (nginx/default.conf.template).
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: { "/api": "http://localhost:8080" },
  },
});
