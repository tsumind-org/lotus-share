import { readFileSync } from 'node:fs';
import { defineConfig } from 'astro/config';

// Tên miền: một nguồn ../ten-mien.json (phiếu 20261201-TMD1).
const { trangSanPham } = JSON.parse(readFileSync(new URL('../ten-mien.json', import.meta.url), 'utf8'));

// Trang tĩnh, không JavaScript phía trình duyệt; CSS tách tệp để CSP style-src 'self' cho qua.
export default defineConfig({
  site: trangSanPham,
  trailingSlash: 'always',
  compressHTML: true,
  build: { format: 'directory', inlineStylesheets: 'never' },
  vite: {
    server: { fs: { allow: ['..'] } },
    build: { assetsInlineLimit: 0 },
  },
});
