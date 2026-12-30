// Kiểm tra khả năng truy cập (ACCESSIBILITY.md của TsuMIND) bằng axe-core: mọi trang trong dist/ ở cả 2 chế độ màu
// (Sáng, Tối - chọn qua localStorage "tsudev-theme" như người dùng bấm nút);
// quy tắc WCAG 2.0/2.1/2.2 mức A và AA. Trang được phục vụ kèm CSP của production; lỗi CSP/console cũng tính là lỗi.
// Chạy sau `npm run build`: `npm run check:a11y` (CI: website.yml). Cần Chromium của Playwright:
// `npx playwright install --with-deps chromium`.
import { chromium } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';
import { danhSachTrang, moMayChu } from './may-chu-tinh.mjs';

const { base, dong } = await moMayChu();
const browser = await chromium.launch();
const tags = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'];
let total = 0;
const list = danhSachTrang();
const CHE_DO = ['light', 'dark'];

/** @param {import('playwright').Page} page @param {string} nhan */
async function kiem(page, nhan) {
  // @axe-core/playwright kéo playwright-core bản riêng (peer >= 1.0): kiểu Page khác bản nhưng cùng API lúc chạy.
  const { violations } = await new AxeBuilder({ page: /** @type {any} */ (page) }).withTags(tags).analyze();
  for (const v of violations) {
    total++;
    console.error(`[a11y] LỖI ${nhan}: ${v.id} (${v.impact}) - ${v.help}`);
    for (const n of v.nodes.slice(0, 5)) console.error(`         ${n.target.join(' ')}: ${n.failureSummary?.split('\n').slice(1).join(' ').trim()}`);
  }
}

// Hai chế độ màu chạy song song, mỗi chế độ quét SONG_SONG trang cùng lúc.
const SONG_SONG = 3;
await Promise.all(CHE_DO.map(async (cheDo) => {
  const context = await browser.newContext();
  await context.addInitScript((c) => { try { localStorage.setItem('tsudev-theme', c); } catch { /* trang lỗi */ } }, cheDo);
  const cho = list.slice();
  const quet = async () => {
    for (let path = cho.shift(); path !== undefined; path = cho.shift()) {
      const page = await context.newPage();
      page.on('console', (m) => { if (m.type() === 'error' && !/404 \(Not Found\)/.test(m.text())) { total++; console.error(`[a11y] LỖI console ${cheDo} ${path}: ${m.text()}`); } });
      page.on('pageerror', (e) => { total++; console.error(`[a11y] LỖI script ${cheDo} ${path}: ${e.message}`); });
      await page.goto(base + path, { waitUntil: 'load' });
      const thucTe = await page.evaluate(() => document.documentElement.dataset.theme);
      if (thucTe !== cheDo) { total++; console.error(`[a11y] LỖI ${cheDo} ${path}: data-theme = ${thucTe}`); }
      // axe bỏ qua nội dung ẩn: mở mọi mục đóng sẵn trước khi quét.
      await page.evaluate(() => document.querySelectorAll('details').forEach((d) => { d.open = true; }));
      await kiem(page, `${cheDo} ${path}`);
      // Trang Tải về: quét thêm khối của từng loại máy (public/theme.js chỉ hiện một khối).
      if (path === '/download/') {
        for (const may of ['windows', 'android', 'linux-arm', 'iphone', 'mac', 'khac', 'khong-ro']) {
          await page.evaluate((m) => { document.documentElement.dataset.thietBi = m; document.documentElement.dataset.mayThat = m; document.documentElement.dataset.trongApp = ''; }, may);
          await kiem(page, `${cheDo} ${path} (${may})`);
        }
      }
      await page.close();
    }
  };
  await Promise.all(Array.from({ length: SONG_SONG }, quet));
  await context.close();
}));
await browser.close();
dong();
console.log(`[a11y] ${list.length} trang x ${CHE_DO.length} chế độ màu, ${total} lỗi`);
process.exit(total ? 1 : 0);
