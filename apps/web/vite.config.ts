import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    port: 5173,
    // Same-origin API calls in dev. Production: Caddy serves both, or VITE_API_ORIGIN.
    proxy: {
      '/api': { target: 'http://localhost:4000', ws: true },
    },
  },
  test: {
    globals: true,
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    // contrast.test.ts reads the design tokens; other styles stay empty in tests.
    css: { include: /index\.css/ },
  },
});
