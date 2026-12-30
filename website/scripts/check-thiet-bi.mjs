// Kiểm trang Tải về và trang chủ bằng các userAgent mẫu (Phase WEB1, phiếu HD-0290), có CSP của production: máy có bản thì đúng MỘT nút
// chính trỏ đúng gói; máy chưa có bản hoặc không chắc thì không có nút chính mà có thẻ chọn; đổi máy, mở mục theo neo, tắt JavaScript.
// Chạy sau `npm run build`: `npm run check:thiet-bi`.
import { chromium } from 'playwright';
import { moMayChu } from './may-chu-tinh.mjs';

const { base, dong } = await moMayChu();
const browser = await chromium.launch();
/** @type {string[]} */
const loi = [];
/** @param {unknown} dk @param {string} mo */
const ky = (dk, mo) => { if (!dk) loi.push(mo); };

const CR = 'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0';
const AN = `Mozilla/5.0 (Linux; Android 10; K) ${CR} Mobile Safari/537.36`;
const IOS = 'AppleWebKit/605.1.15 (KHTML, like Gecko)';
const LINUX = `Mozilla/5.0 (X11; Linux x86_64) ${CR} Safari/537.36`;
const WIN = `Mozilla/5.0 (Windows NT 10.0; Win64; x64) ${CR} Safari/537.36`;
/**
 * `tai`: khuôn tên tệp của nút chính (không có = chưa có bản/không chắc); `may`: data-thiet-bi mong đợi; `chip`: giá trị trả lời của
 * userAgentData (không có = trình duyệt không hỗ trợ, như Safari và Firefox).
 * @typedef {{ ten: string; ua: string; may: string; nut: string; tai?: RegExp; cham?: number; tay?: boolean; chip?: string; bit?: string; trongApp?: boolean }} Ca
 */
/** @type {Ca[]} */
const CA = [
  { ten: 'Windows Chrome', ua: WIN, may: 'windows', nut: 'Tải cho Windows', tai: /windows-x64-setup\.exe$/, chip: 'x86' },
  { ten: 'Windows Firefox', ua: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0', may: 'windows', nut: 'Tải cho Windows', tai: /windows-x64-setup\.exe$/ },
  { ten: 'Windows ARM', ua: WIN, may: 'windows(-arm)?', nut: 'Tải cho Windows', tai: /windows-(x64|arm64)-setup\.exe$/, chip: 'arm' },
  { ten: 'Windows 7', ua: 'Mozilla/5.0 (Windows NT 6.1; Win64; x64; rv:115.0) Gecko/20100101 Firefox/115.0', may: 'khac', nut: 'Tải Lotus Share' },
  { ten: 'Android Chrome', ua: AN, may: 'android', nut: 'Tải cho Android', tai: /android-universal\.apk$/, cham: 5, tay: true, chip: '' },
  { ten: 'Android trong Zalo', ua: 'Mozilla/5.0 (Linux; Android 14; SM-A546E; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/143.0.0.0 Mobile Safari/537.36 Zalo android/12121250', may: 'android', nut: 'Tải cho Android', tai: /android-universal\.apk$/, cham: 5, tay: true, trongApp: true },
  { ten: 'Android trong Facebook', ua: `${AN} [FB_IAB/FB4A;FBAV/540.0.0.0;]`, may: 'android', nut: 'Tải cho Android', tai: /android-universal\.apk$/, cham: 5, tay: true, trongApp: true },
  { ten: 'Android chế độ máy tính', ua: LINUX, may: 'khong-ro', nut: 'Tải Lotus Share', cham: 5, tay: true },
  { ten: 'Linux', ua: LINUX, may: 'linux', nut: 'Tải cho Linux', tai: /linux-x86-64\.AppImage$/, chip: 'x86' },
  { ten: 'Linux ARM', ua: LINUX, may: 'linux-arm', nut: 'Tải cho Linux', tai: /linux-arm-64\.AppImage$/, chip: 'arm' },
  { ten: 'Linux ARM 32-bit', ua: LINUX, may: 'khong-ro', nut: 'Tải Lotus Share', chip: 'arm', bit: '32' },
  { ten: 'iPhone', ua: `Mozilla/5.0 (iPhone; CPU iPhone OS 16_7 like Mac OS X) ${IOS} Version/16.6 Mobile/15E148 Safari/604.1`, may: 'iphone', nut: 'Tải Lotus Share', cham: 5, tay: true },
  { ten: 'iPad báo là Mac', ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${IOS} Version/26.0 Safari/605.1.15`, may: 'iphone', nut: 'Tải Lotus Share', cham: 5, tay: true },
  { ten: 'Mac', ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${IOS} Version/26.0 Safari/605.1.15`, may: 'mac', nut: 'Tải Lotus Share' },
  { ten: 'Chromebook', ua: `Mozilla/5.0 (X11; CrOS x86_64 14541.0.0) ${CR} Safari/537.36`, may: 'khac', nut: 'Tải Lotus Share', chip: 'x86' },
  { ten: 'Trình duyệt lạ', ua: 'TrinhDuyetLa/1.0', may: 'khong-ro', nut: 'Tải Lotus Share' },
];
const NUT_CHINH = '#noi-dung a.nut--chinh:visible';

/** @param {import('playwright').BrowserContext} ctx @param {string} ten */
async function moTrang(ctx, ten) {
  const page = await ctx.newPage();
  page.on('console', (m) => { if (m.type() === 'error') loi.push(`${ten}: console: ${m.text()}`); });
  page.on('pageerror', (e) => loi.push(`${ten}: script: ${e.message}`));
  return page;
}

/** @param {Ca} c */
async function kiemCa(c) {
  const ctx = await browser.newContext({ userAgent: c.ua, hasTouch: !!c.tay, isMobile: !!c.tay, viewport: c.tay ? { width: 390, height: 844 } : { width: 1280, height: 900 } });
  await ctx.addInitScript(({ cham, chip, bit }) => {
    Object.defineProperty(navigator, 'maxTouchPoints', { get: () => cham });
    Object.defineProperty(navigator, 'userAgentData', { get: () => (chip === null ? undefined : { getHighEntropyValues: () => Promise.resolve({ architecture: chip, bitness: bit }) }) });
  }, { cham: c.cham ?? 0, chip: c.chip ?? null, bit: c.bit ?? '64' });
  const page = await moTrang(ctx, c.ten);
  await page.goto(`${base}/download/`, { waitUntil: 'load' });
  const may = await page.locator('html').getAttribute('data-thiet-bi') ?? '';
  ky(new RegExp(`^${c.may}$`).test(may), `${c.ten}: nhận ra "${may}", cần "${c.may}"`);
  const nut = await page.locator(NUT_CHINH).evaluateAll((ds) => ds.map((a) => a.getAttribute('href') ?? ''));
  ky(nut.length === (c.tai ? 1 : 0), `${c.ten}: ${nut.length} nút chính: ${nut.join(', ')}`);
  if (c.tai) ky(c.tai.test(nut[0] ?? ''), `${c.ten}: nút chính trỏ ${nut[0]}`);
  ky(await page.locator('.chon-may a:visible').count() === 3, `${c.ten}: không đủ 3 thẻ chọn máy`);
  ky(await page.locator('.may:visible').count() === (c.may === 'khong-ro' ? 0 : 1), `${c.ten}: sai số khối máy đang hiện`);
  ky(await page.locator('.khi-trong-app').isVisible() === !!c.trongApp, `${c.ten}: sai lời nhắc mở bằng trình duyệt`);
  ky(await page.locator('.qua-dien-thoai').isVisible() === !['android', 'iphone'].includes(c.may), `${c.ten}: mã QR hiện sai chỗ`);
  ky(await page.locator('details[open]').count() === 0, `${c.ten}: mục nâng cao phải đóng sẵn`);
  ky(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth), `${c.ten}: trang tràn ngang`);
  await page.goto(`${base}/`, { waitUntil: 'load' });
  const nhan = (await page.locator(NUT_CHINH).allInnerTexts()).map((x) => x.trim());
  ky(nhan.length === 2 && nhan.every((x) => x === c.nut), `${c.ten}: nút trang chủ: ${JSON.stringify(nhan)}, cần "${c.nut}"`);
  await ctx.close();
}

/** Đổi sang máy khác, mở mục đóng sẵn theo các neo cũ. */
async function kiemNeo() {
  const ctx = await browser.newContext({ userAgent: WIN });
  const page = await moTrang(ctx, 'đổi máy');
  await page.goto(`${base}/download/`, { waitUntil: 'load' });
  await page.locator('.chon-may a', { hasText: 'Android' }).click();
  await page.waitForFunction(() => document.documentElement.dataset.thietBi === 'android');
  ky(await page.locator(NUT_CHINH).count() === 1 && /\.apk$/.test(await page.locator(NUT_CHINH).getAttribute('href') ?? ''), 'đổi sang Android: sai nút chính');
  ky(await page.locator('.qua-dien-thoai').isVisible(), 'máy Windows chọn Android: mã QR phải còn hiện');
  await page.goBack();
  await page.waitForFunction(() => document.documentElement.dataset.thietBi === 'windows', undefined, { timeout: 5000 }).catch(() => loi.push('bấm Back: không trở lại khối Windows'));
  for (const neo of ['cai-bang-lenh', 'chon-goi', 'kiem-tra', 'kiem-chung', 'windows', 'linux', 'android', 'khong-thay-nhau', 'chuyen-doi', 'tai-nhanh', 'goi-windows-x64']) {
    await page.goto('about:blank');
    await page.goto(`${base}/download/#${neo}`, { waitUntil: 'load' });
    const kq = await page.evaluate((n) => {
      const e = document.getElementById(n);
      const r = e?.getBoundingClientRect();
      return { mo: e?.closest('details')?.open, trongMan: !!r && r.height > 0 && r.top >= 0 && r.top < window.innerHeight };
    }, neo);
    ky(kq.mo && kq.trongMan, `neo #${neo}: ${JSON.stringify(kq)}`);
  }
  // Ứng dụng và tài liệu đã phát hành mở /tai-ve/ (HD-0245): 301 phải giữ chuỗi truy vấn và neo.
  await page.goto('about:blank');
  await page.goto(`${base}/tai-ve/?tu=app#kiem-tra`, { waitUntil: 'load' });
  ky(page.url() === `${base}/download/?tu=app#kiem-tra`, `đường dẫn cũ /tai-ve/ dẫn tới ${page.url()}`);
  await ctx.close();
}

/** userAgentData ném lỗi, hoặc trả lời sau khi người dùng đã chọn thẻ: không hỏng trang, không đè lựa chọn. */
async function kiemUaData() {
  const hong = await browser.newContext({ userAgent: WIN });
  await hong.addInitScript(() => Object.defineProperty(navigator, 'userAgentData', { get: () => ({ getHighEntropyValues() { throw new Error('bị chặn'); } }) }));
  const p1 = await moTrang(hong, 'userAgentData ném lỗi');
  await p1.goto(`${base}/download/#kiem-tra`, { waitUntil: 'load' });
  ky(await p1.locator('details[open] #kiem-tra').count() === 1 && await p1.locator(NUT_CHINH).count() === 1, 'userAgentData ném lỗi: trang hỏng');
  await hong.close();
  const muon = await browser.newContext({ userAgent: LINUX });
  await muon.addInitScript(() => Object.defineProperty(navigator, 'userAgentData', { get: () => ({ getHighEntropyValues: () => new Promise((r) => { Object.assign(window, { traLoi: () => r({ architecture: 'arm', bitness: '64' }) }); }) }) }));
  const p2 = await moTrang(muon, 'userAgentData trả lời muộn');
  await p2.goto(`${base}/download/`, { waitUntil: 'load' });
  await p2.locator('.chon-may a', { hasText: 'Android' }).click();
  await p2.waitForFunction(() => document.documentElement.dataset.thietBi === 'android');
  await p2.evaluate(async () => { /** @type {any} */ (window).traLoi(); await new Promise((r) => setTimeout(r, 50)); });
  ky(await p2.locator('html').getAttribute('data-thiet-bi') === 'android', 'userAgentData trả lời muộn đè lựa chọn của người dùng');
  ky(await p2.locator('html').getAttribute('data-may-that') === 'linux-arm', 'userAgentData trả lời muộn: không ghi nhận máy ARM');
  await muon.close();
}

/** Tắt JavaScript: đủ thẻ chọn, bấm thẻ thì hiện đúng một nút chính. */
async function kiemKhongJs() {
  const ctx = await browser.newContext({ javaScriptEnabled: false });
  const page = await ctx.newPage();
  await page.goto(`${base}/download/`);
  ky(await page.locator('.chon-may a').count() === 3 && await page.locator(NUT_CHINH).count() === 0, 'tắt JavaScript: cần 3 thẻ chọn, chưa có nút chính');
  for (const [ten, tai] of /** @type {[string, RegExp][]} */ ([['Windows', /setup\.exe$/], ['Android', /\.apk$/], ['Linux', /\.AppImage$/]])) {
    await page.locator('.chon-may a', { hasText: ten }).click();
    const nut = page.locator(NUT_CHINH);
    ky(await nut.count() === 1 && tai.test(await nut.getAttribute('href') ?? ''), `tắt JavaScript, chọn ${ten}: sai nút chính`);
  }
  await ctx.close();
}

await Promise.all([...CA.map(kiemCa), kiemNeo(), kiemUaData(), kiemKhongJs()]);
await browser.close();
dong();
for (const l of loi) console.error('[thiet-bi] LỖI', l);
console.log(`[thiet-bi] ${CA.length} loại máy, ${loi.length} lỗi`);
process.exit(loi.length ? 1 : 0);
