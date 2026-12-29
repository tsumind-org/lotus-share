// Kiểm tra bản build (ECOSYSTEM_IDENTITY mục 2.2 và 4): mọi trang có title đúng khuôn, og:site_name = TsuMIND, canonical
// không www, description 120-160 ký tự, không CSS nội tuyến (CSP), script duy nhất là /theme.js nạp chặn trong <head>
// trước stylesheet và được CSP cho phép, liên kết mở tab mới có rel đủ,
// chỉ dùng gạch ngang ngắn trong chữ hiển thị (AGENTS.md mục 7), liên kết nội bộ không gãy.
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { DONG_301, DUONG_CU } from './duong-cu.mjs';

const dist = join(dirname(fileURLToPath(import.meta.url)), '../dist');
// Tên miền: một nguồn ../ten-mien.json (phiếu 20261201-TMD1).
const TEN_MIEN = JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), '../../ten-mien.json'), 'utf8'));
const SITE = TEN_MIEN.trangSanPham;
// Tài khoản/Org GitHub của hệ - giữ khớp CHU_HE ở src/lib/noi-dung.ts.
const CHU_HE = 'tsumind-org|tsudev-org|tsudev-tsudev|tsumind-tsudev|tsumind-dev|nguyentrangtinhsu|tsugamelabs|tsutmylink';
const GH_HE = new RegExp(`(?:github\\.com/(?:orgs/|sponsors/|users/)?|gist\\.github\\.com/|raw\\.githubusercontent\\.com/|codeload\\.github\\.com/|api\\.github\\.com/(?:repos|orgs|users)/)(?:${CHU_HE})(?![\\w-])|(?<![\\w.-])(?:${CHU_HE})\\.github\\.io`, 'i');
const GH_DIA_CHI = new RegExp(`(?<![\\w.-])(?:${CHU_HE})/[\\w.-]+`, 'i');
const GH_TEN = new RegExp(`@(?:${CHU_HE})(?![\\w-])`, 'i');
/** @type {string[]} */
const loi = [];
/** @type {[string, string][]} */
const lienKet = [];
/** @param {string} thuMuc */
function duyet(thuMuc) {
  for (const e of readdirSync(thuMuc, { withFileTypes: true })) {
    const p = join(thuMuc, e.name);
    if (e.isDirectory()) duyet(p);
    else if (e.isFile() && e.name.endsWith('.html')) kiemTra(p, readFileSync(p, 'utf8'));
  }
}
/** @param {string} tep @param {string} html */
function kiemTra(tep, html) {
  const ten = tep.slice(dist.length);
  const title = html.match(/<title>([^<]*)<\/title>/)?.[1] ?? '';
  if (!/^(.+ - )?Lotus Share \| TsuMIND$/.test(title)) loi.push(`${ten}: title sai khuôn: ${title}`);
  if (!html.includes('<meta property="og:site_name" content="TsuMIND">')) loi.push(`${ten}: thiếu og:site_name TsuMIND`);
  if (!html.includes(`<link rel="canonical" href="${SITE}/`)) loi.push(`${ten}: thiếu canonical ${SITE}`);
  if (!html.includes(`<meta property="og:url" content="${SITE}/`)) loi.push(`${ten}: og:url không trỏ ${SITE}`);
  const mota = html.match(/<meta name="description" content="([^"]*)"/)?.[1] ?? '';
  const dai = [...mota.replace(/&[a-z#0-9]+;/g, 'x')].length;
  if (dai < 120 || dai > 160) loi.push(`${ten}: description ${dai} ký tự (cần 120-160)`);
  // Script: đúng một thẻ <script src="/theme.js"></script> (không defer/async/module: phải chặn để không nháy màu),
  // nằm trong <head> và trước stylesheet đầu tiên. Script nội tuyến bị CSP chặn im lặng ở production.
  const theScript = [...html.matchAll(/<script(?![^>]*type="application\/ld\+json")[^>]*>/g)].map((m) => m[0]);
  if (theScript.length !== 1 || theScript[0] !== '<script src="/theme.js">') loi.push(`${ten}: script phải đúng một <script src="/theme.js">: ${theScript.join(' ')}`);
  const viTriScript = html.indexOf('<script src="/theme.js">');
  const viTriCss = html.search(/<link[^>]*rel="stylesheet"/);
  if (viTriScript < 0 || viTriScript > html.indexOf('</head>') || (viTriCss >= 0 && viTriScript > viTriCss)) loi.push(`${ten}: theme.js phải nằm trong <head>, trước stylesheet`);
  // Bộ chọn giao diện (phiếu 20261110-05): đúng ba lựa chọn, radiogroup, nằm ở chân trang; mặc định Tối.
  const luaChon = [...html.matchAll(/data-chon-giao-dien="([a-z]+)"/g)].map((m) => m[1]).join(',');
  if (luaChon !== 'light,dark,system') loi.push(`${ten}: bộ chọn giao diện cần đúng light,dark,system: ${luaChon}`);
  const viTriChon = html.indexOf('id="giao-dien"');
  if (viTriChon < html.indexOf('<footer') || !/id="giao-dien" role="radiogroup" aria-label="Giao diện"/.test(html)) loi.push(`${ten}: bộ chọn giao diện phải là radiogroup trong <footer>`);
  if (!/<html lang="vi" data-theme="dark" data-product="lotus">/.test(html)) loi.push(`${ten}: <html> phải có data-theme="dark" (mặc định trước theme.js) + data-product="lotus" (bản sắc tsumind-standards v5.0.0)`);
  if (/<style[\s>]/.test(html) || / style="/.test(html)) loi.push(`${ten}: có CSS nội tuyến (CSP chặn)`);
  for (const a of html.matchAll(/<a [^>]*target="_blank"[^>]*>/g)) {
    if (!a[0].includes('rel="noopener noreferrer"')) loi.push(`${ten}: thiếu rel noopener noreferrer: ${a[0]}`);
  }
  // Em-dash/en-dash trong phần chữ do trang này viết. Nhật ký thay đổi và văn bản giấy phép sao
  // nguyên văn nên được bỏ qua.
  if (!/^\/(changelog|license)\//.test(ten)) {
    const chu = html.replace(/<pre[\s\S]*?<\/pre>/g, '').replace(/<[^>]+>/g, ' ');
    if (/[\u2013\u2014]/.test(chu)) loi.push(`${ten}: có em-dash/en-dash trong chữ hiển thị`);
  }
  for (const m of html.matchAll(/(?:href|src)="(\/[^"#?]*)/g)) lienKet.push([ten, m[1] ?? '']);
  // PRODUCT_POLICY 3.10 (ADR-0036, HD-0220): không liên kết/địa chỉ tới GitHub của hệ - bắt cả URL từ nội dung động (bản phát
  // hành, Markdown, bản chụp dữ liệu) mà cổng tĩnh không thấy. Lệnh cài trong <pre>/<code> (chữ, không bấm được) được giữ.
  for (const m of html.matchAll(/(?:href|src|srcset|content)="([^"]*)"/g)) {
    if (GH_HE.test(decodeURIComponent((m[1] ?? '').replace(/%(?![0-9a-f]{2})/gi, '%25')))) loi.push(`${ten}: dẫn tới GitHub của hệ: ${m[1]}`);
  }
  // Chỉ khối lệnh <pre> (sao chép được) được miễn; <code> nội dòng giữa đoạn văn vẫn xét.
  // Bỏ thẻ theo cả giá trị thuộc tính trong nháy (`data-chep` có thể chứa `>`, vd. `<phiên bản>`).
  const chuNgoaiMa = html.replace(/<pre[\s>][\s\S]*?<\/pre>/g, ' ').replace(/<(?:[^>"']|"[^"]*"|'[^']*')*>/g, ' ');
  if (GH_HE.test(chuNgoaiMa) || GH_DIA_CHI.test(chuNgoaiMa) || GH_TEN.test(chuNgoaiMa)) loi.push(`${ten}: chữ hiển thị có địa chỉ/tài khoản GitHub của hệ (ngoài khối lệnh)`);
}
duyet(dist);
// CSP của production (public/_headers -> dist/_headers): cho phép script cùng nguồn, không 'unsafe-inline'/'unsafe-eval'
const csp = readFileSync(join(dist, '_headers'), 'utf8').match(/Content-Security-Policy:\s*(.+)/)?.[1] ?? '';
const scriptSrc = csp.split(';').map((x) => x.trim()).find((x) => x.startsWith('script-src ')) ?? '';
if (!scriptSrc.split(/\s+/).includes("'self'")) loi.push(`_headers: CSP thiếu script-src 'self' (theme.js sẽ bị chặn): ${csp}`);
if (/'unsafe-(inline|eval)'/.test(csp)) loi.push(`_headers: CSP không được có 'unsafe-inline'/'unsafe-eval'`);
if (!existsSync(join(dist, 'theme.js'))) loi.push('thiếu dist/theme.js');
// Đường tải /tai/* là chuyển hướng 302 trong _redirects (scripts/tao-chuyen-huong.mjs), không phải tệp trong dist.
const chuyenHuong = new Set(existsSync(join(dist, '_redirects'))
  ? readFileSync(join(dist, '_redirects'), 'utf8').split('\n').filter(Boolean).map((d) => d.split(' ')[0])
  : []);
// Đường dẫn cũ (HD-0245) phải 301 thẳng tới trang có thật, và không trang nào còn liên kết tới (bỏ khỏi tập được phép).
{
  const dong = existsSync(join(dist, '_redirects')) ? readFileSync(join(dist, '_redirects'), 'utf8').split('\n') : [];
  for (const d of DONG_301) if (!dong.includes(d)) loi.push(`_redirects: thiếu dòng "${d}"`);
  for (const [cu, moi] of DUONG_CU) {
    if (!existsSync(join(dist, moi, 'index.html'))) loi.push(`_redirects: đích ${moi} của ${cu} không có trang`);
    if (existsSync(join(dist, cu, 'index.html'))) loi.push(`dist còn trang ở đường dẫn cũ ${cu}/`);
    for (const x of [cu, `${cu}/`]) {
      chuyenHuong.delete(x);
      for (const [ten, duong] of lienKet) if (duong === x) loi.push(`${ten}: còn liên kết tới đường dẫn cũ ${x}`);
    }
  }
}
for (const [ten, duong] of lienKet) {
  const dich = join(dist, decodeURI(duong));
  if (!chuyenHuong.has(duong) && !existsSync(dich) && !existsSync(join(dich, 'index.html'))) loi.push(`${ten}: liên kết nội bộ gãy: ${duong}`);
}
// Tệp phiên bản cho cơ chế bắt buộc cập nhật (docs/vi/CAP-NHAT-BAT-BUOC.md): đúng khuôn mà ứng dụng chấp nhận,
// toiThieu <= moiNhat <= số build trong app/pubspec.yaml (không công bố bản chưa có, không chặn bản mới nhất).
{
  let pb;
  try { pb = JSON.parse(readFileSync(join(dist, 'phien-ban-v2.json'), 'utf8')); } catch (e) { loi.push(`phien-ban-v2.json: ${e instanceof Error ? e.message : String(e)}`); }
  if (pb) {
    const pubspec = readFileSync(join(dirname(fileURLToPath(import.meta.url)), '../../app/pubspec.yaml'), 'utf8');
    const [, ver, build] = pubspec.match(/^version: (\d+\.\d+\.\d+)\+(\d+)$/m) ?? [];
    if (pb.schema !== 1 || !/^\d+\.\d+\.\d+$/.test(pb.phienBan ?? '')) loi.push('phien-ban-v2.json: sai schema/phienBan');
    if (!Number.isInteger(pb.moiNhat) || !Number.isInteger(pb.toiThieu) || pb.toiThieu < 1 || pb.toiThieu > pb.moiNhat)
      loi.push('phien-ban-v2.json: cần số nguyên 1 <= toiThieu <= moiNhat');
    if (!build || pb.moiNhat > Number(build)) loi.push(`phien-ban-v2.json: moiNhat ${pb.moiNhat} lớn hơn số build pubspec ${build}`);
    if (pb.moiNhat === Number(build) && pb.phienBan !== ver) loi.push(`phien-ban-v2.json: phienBan ${pb.phienBan} khác pubspec ${ver}`);
    // ganDay (huy hiệu bản cũ, APP_INTEGRITY 2.6 trường `recent`): tuỳ chọn; có thì giảm dần, không trùng, [0] == moiNhat,
    // tối đa 10 - sai thì ứng dụng bỏ qua trường và chỉ hiện vàng, nên chặn ở đây.
    if (pb.ganDay !== undefined) {
      const g = pb.ganDay;
      const ok = Array.isArray(g) && g.length >= 1 && g.length <= 10 && g[0] === pb.moiNhat
        && g.every((b, i) => Number.isInteger(b) && b >= 1 && (i === 0 || b < g[i - 1]));
      if (!ok) loi.push('phien-ban-v2.json: ganDay phải giảm dần, không trùng, phần tử đầu = moiNhat, 1-10 mục');
    }
    // phien-ban.json: chỉ cho bản 26.11.1901 trở về trước. Số build sau 26111901 phải nhân 10, nếu không APK tách ABI cũ
    // (versionCode 261119011-261119013, so thẳng) không bao giờ thấy bản mới; từ 26111901 trở xuống giữ nguyên.
    let cu;
    try { cu = JSON.parse(readFileSync(join(dist, 'phien-ban.json'), 'utf8')); } catch (e) { loi.push(`phien-ban.json: ${e instanceof Error ? e.message : String(e)}`); }
    if (cu) {
      const soCu = (/** @type {number} */ b) => (b > 26111901 ? b * 10 : b);
      if (cu.schema !== 1 || cu.phienBan !== pb.phienBan) loi.push('phien-ban.json: schema/phienBan phải trùng phien-ban-v2.json');
      for (const k of ['moiNhat', 'toiThieu'])
        if (cu[k] !== soCu(pb[k])) loi.push(`phien-ban.json: ${k} phải là ${soCu(pb[k])} (đang là ${cu[k]})`);
    }
  }
}
// Bản sắc tsumind-standards v5.0.0 (DESIGN_SYSTEM mục 1.2.1): CSS build phải mang khối data-product=lotus từ
// .standards/tokens/products.css; CSS riêng không được tự khai vai trò nhấn (--primary, --accent...) hay mã màu cũ.
{
  const thuMucCss = join(dist, '_astro');
  const css = readdirSync(thuMucCss).filter((f) => f.endsWith('.css')).map((f) => readFileSync(join(thuMucCss, f), 'utf8')).join('\n');
  if (!/\[data-product=["']?lotus["']?\]\{[^}]*--primary:/.test(css)) loi.push('CSS: thiếu khối [data-product=lotus] của .standards/tokens/products.css');
  const nguon = join(dirname(fileURLToPath(import.meta.url)), '../src');
  /** @type {(d: string) => string[]} */
  const quet = (d) => readdirSync(d, { withFileTypes: true }).flatMap((e) => e.isDirectory() ? quet(join(d, e.name)) : [join(d, e.name)]);
  for (const f of quet(nguon).filter((f) => /\.(css|astro)$/.test(f))) {
    const s = readFileSync(f, 'utf8');
    const tuKhai = s.match(/--(text-link|primary(-hover|-active)?|on-primary|focus-ring|accent|glow[\w-]*|icon-info|icon-nav|bg-[a-z]+|text-(primary|secondary|muted)|border(-strong|-control)?|radius-[a-z]+)\s*:/);
    if (tuKhai) loi.push(`${f.slice(nguon.length)}: tự khai token ${tuKhai[0]} (dùng .standards/tokens/)`);
    if (/#a970ff|#7c3aed/i.test(s)) loi.push(`${f.slice(nguon.length)}: còn mã tím cũ dùng chung với TsuFiles`);
  }
}
// Tệp tĩnh không đọc được ten-mien.json: đối chiếu ở đây. wrangler.jsonc routes phải khai ĐỦ host mới + host cũ - deploy
// đồng bộ ĐÈ custom domain, host không khai bị GỠ (AKB tsumind-infra#LES-20261201-0910-9f92).
{
  if (!readFileSync(join(dist, 'robots.txt'), 'utf8').includes(`Sitemap: ${SITE}/sitemap.xml`)) loi.push(`robots.txt: Sitemap không trỏ ${SITE}`);
  const sec = readFileSync(join(dist, '.well-known/security.txt'), 'utf8');
  if (!sec.includes(`Canonical: ${SITE}/.well-known/security.txt`) || !sec.includes(`Policy: ${SITE}/`)) loi.push(`security.txt: Canonical/Policy không trỏ ${SITE}`);
  if (!readFileSync(join(dist, 'sitemap.xml'), 'utf8').includes(`<loc>${SITE}/</loc>`)) loi.push(`sitemap.xml: không trỏ ${SITE}`);
  const wr = readFileSync(join(dirname(fileURLToPath(import.meta.url)), '../wrangler.jsonc'), 'utf8');
  const routes = [...wr.matchAll(/"pattern":\s*"([^"]+)",\s*"custom_domain":\s*true/g)].map((m) => m[1]).sort();
  const can = [TEN_MIEN.trangSanPham, TEN_MIEN.trangSanPhamCu].map((u) => new URL(u).host).sort();
  if (JSON.stringify(routes) !== JSON.stringify(can)) loi.push(`wrangler.jsonc routes ${routes.join(', ')} khác ten-mien.json ${can.join(', ')}`);
}
for (const l of loi) console.error('[check-dist] LỖI', l);
console.log(`[check-dist] ${loi.length} lỗi`);
process.exit(loi.length ? 1 : 0);
