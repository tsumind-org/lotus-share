// Chụp số liệu GitHub cho trang /ban-quyen/ (phiếu 20261125-BQ1): tác giả, đồng tác giả, contributors của repo gốc
// localsend/localsend + repo lotus-share, danh sách phiên bản (Release). Mẫu: tsutramon `website/scripts/ban-quyen-github.mjs`.
//
//   node scripts/ban-quyen-github.mjs           # tải, ghi src/data/ban-quyen.json + ảnh đại diện public/ban-quyen/anh/
//   node scripts/ban-quyen-github.mjs --check   # chỉ báo bản chụp có lệch GitHub không (exit 3 nếu lệch, 1 nếu lỗi)
//
// Vì sao BẢN CHỤP đã commit: trang là tệp tĩnh, CSP `img-src 'self'`, người xem KHÔNG gọi GitHub (không lộ IP cho bên
// thứ ba), build không phụ thuộc mạng. Ảnh đại diện tải về 80 px (`?s=80`) và tự host. Workflow
// `.github/workflows/ban-quyen.yml` chạy `--check` hằng tuần, lệch thì mở issue; chụp lại trên máy rồi mở PR.
//
// Repo lotus-share trên GitHub MANG CẢ LỊCH SỬ của repo gốc (tách từ đó), nên contributors API của nó đếm cả commit
// thừa hưởng. Phần "của Lotus Share" của mỗi người = số commit ở lotus-share TRỪ số commit ở repo gốc (âm thì 0):
// commit thừa hưởng đã nằm ở nhóm repo gốc, không ghi công hai lần. Người chỉ có ở lotus-share giữ nguyên số.
// Đây là ƯỚC LƯỢNG: người vừa góp ở repo gốc sau thời điểm tách vừa có commit mới ở lotus-share có thể bị đếm thiếu ở
// nhóm Lotus Share (vẫn có mặt ở nhóm repo gốc nên không mất ghi công). API contributors chỉ trả tối đa ~500 tài khoản
// đầu theo số commit; vượt ngưỡng thì phần đuôi không có trong danh sách (hiện ~250, còn xa).
//
// Lọc (AKB LES-20261125-1630-f807): bot (`type: Bot`, đuôi `[bot]`), tài khoản tự động GitHub không gắn `Bot`
// (weblate, claude...), tài khoản của chủ dự án (đã là "Tác giả"). Commit không gắn tài khoản GitHub (anon) không
// tính. Có `GITHUB_TOKEN` thì dùng (CI; máy cục bộ: `GITHUB_TOKEN=$(gh auth token --user tsumind-tsudev) node ...`).
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const WEB = join(dirname(fileURLToPath(import.meta.url)), '..');
const OUT = join(WEB, 'src', 'data', 'ban-quyen.json');
const ANH = join(WEB, 'public', 'ban-quyen', 'anh');

// GHLINK-MAY: GitHub REST API (contributors, releases) lúc chụp số liệu; trang không in repo này (PRODUCT_POLICY 3.10)
const REPO = 'tsumind-org/lotus-share';
const REPO_GOC = 'localsend/localsend';
const TAC_GIA_GOC = 'Tienisto';
/** Tài khoản GitHub của chủ dự án (TsuMIND) - hiện chung một chữ "Tác giả", không tính là contributor. */
const CHU_DU_AN = ['tsumind-dev', 'tsumind-tsudev', 'tsudev-tsudev', 'nguyentrangtinhsu', 'b4djl1h']; // TMNC-EXCEPTION: tên tài khoản cũ
/** Tài khoản tự động không phải người (GitHub không gắn `type: Bot`). */
const TU_DONG = ['imgbotapp', 'claude', 'copilot', 'github-actions', 'web-flow', 'actions-user', 'weblate', 'dependabot'];
const BO_QUA = new Set([...CHU_DU_AN, ...TU_DONG].map((l) => l.toLowerCase()));
const TRAN_TRANG = 20; // 2000 mục - trần an toàn, vượt là dừng chứ không lặp mãi
const SONG_SONG = 8;   // số yêu cầu đồng thời khi tải tên/ảnh (~250 người)
const LOGIN_RE = /^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$/;

/** @typedef {{ login: string, id: number, type: string, commit: number, hoSo: string }} Contrib */
/** @typedef {{ id: number, ten: string, anh: string }} HoSo */

/** @param {string} msg @returns {never} */
function loi(msg) {
  console.error(`[ban-quyen-github] LỖI: ${msg}`);
  process.exit(1);
}

function headers() {
  /** @type {Record<string, string>} */
  const h = { Accept: 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28', 'User-Agent': 'lotus-share-website' };
  if (process.env.GITHUB_TOKEN) h.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
  return h;
}

/** @param {string} url @returns {Promise<{ body: any, next: string | null }>} */
async function layJson(url) {
  const res = await fetch(url, { headers: headers(), signal: AbortSignal.timeout(20000) });
  if (res.status === 204) return { body: [], next: null };
  if (!res.ok) loi(`${url}: GitHub trả HTTP ${res.status} (${(await res.text()).slice(0, 200)})`);
  const next = /<([^>]+)>;\s*rel="next"/.exec(res.headers.get('link') || '');
  return { body: await res.json(), next: next?.[1] ?? null };
}

/** @param {string} dau @returns {Promise<any[]>} */
async function layHet(dau) {
  /** @type {any[]} */
  const all = [];
  /** @type {string | null} */
  let url = dau;
  for (let trang = 0; url; trang++) {
    if (trang >= TRAN_TRANG) loi(`${url}: quá ${TRAN_TRANG} trang`);
    const { body, next } = await layJson(url);
    if (!Array.isArray(body)) loi(`${url}: phản hồi không phải mảng`);
    all.push(...body);
    url = next;
  }
  return all;
}

/** @param {Contrib} c */
const laNguoi = (c) => LOGIN_RE.test(c.login) && c.type !== 'Bot' && !/\[bot\]$/i.test(c.login) && !BO_QUA.has(c.login.toLowerCase());

/** @param {string} repo @returns {Promise<Contrib[]>} */
async function contributors(repo) {
  const ds = await layHet(`https://api.github.com/repos/${repo}/contributors?per_page=100`);
  return ds.map((/** @type {any} */ c) => ({ login: String(c.login || ''), id: Number(c.id), type: c.type, commit: Number(c.contributions) || 0, hoSo: String(c.html_url || '') }));
}

/** Chạy `fn` trên từng phần tử, tối đa SONG_SONG cùng lúc, giữ thứ tự. */
/** @template T, U @param {T[]} ds @param {(x: T) => Promise<U>} fn @returns {Promise<U[]>} */
async function songSong(ds, fn) {
  /** @type {U[]} */
  const kq = new Array(ds.length);
  let i = 0;
  await Promise.all(Array.from({ length: Math.min(SONG_SONG, ds.length) }, async () => {
    while (i < ds.length) {
      const j = i++;
      kq[j] = await fn(/** @type {T} */ (ds[j]));
    }
  }));
  return kq;
}

/** Tên hiển thị trên hồ sơ GitHub (có thể trống). Bỏ ký tự điều khiển/định hướng (chữ do người khác đặt). */
/** @param {string} login */
async function tenHienThi(login) {
  const { body } = await layJson(`https://api.github.com/users/${encodeURIComponent(login)}`);
  const ten = typeof body.name === 'string' ? body.name.replace(/[\p{Cc}\p{Cf}]/gu, '').trim().slice(0, 80) : '';
  return ten && ten !== login ? ten : '';
}

/** Ngày theo giờ Việt Nam, DD/MM/YYYY. */
/** @param {string} iso */
const ngayVN = (iso) => new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Ho_Chi_Minh', day: '2-digit', month: '2-digit', year: 'numeric' }).format(new Date(iso));

async function phienBan() {
  const ds = await layHet(`https://api.github.com/repos/${REPO}/releases?per_page=100`);
  const latest = (await layJson(`https://api.github.com/repos/${REPO}/releases/latest`)).body;
  return ds
    .filter((/** @type {any} */ r) => !r.draft && r.published_at)
    .sort((/** @type {any} */ a, /** @type {any} */ b) => b.published_at.localeCompare(a.published_at))
    .map((/** @type {any} */ r) => {
      const tag = String(r.tag_name);
      if (!/^[A-Za-z0-9._-]{1,40}$/.test(tag)) loi(`tag lạ: ${tag}`);
      return {
        tag,
        ngay: ngayVN(r.published_at),
        moiNhat: tag === latest.tag_name,
        thuNghiem: Boolean(r.prerelease),
      };
    });
}

/** @param {number} id */
async function taiAnh(id) {
  if (!Number.isSafeInteger(id) || id <= 0) loi(`id tài khoản không hợp lệ: ${id}`);
  for (const ext of ['png', 'jpg']) if (existsSync(join(ANH, `${id}.${ext}`))) return `${id}.${ext}`;
  const res = await fetch(`https://avatars.githubusercontent.com/u/${id}?s=80&v=4`, { signal: AbortSignal.timeout(20000) });
  if (!res.ok) loi(`ảnh đại diện ${id}: HTTP ${res.status}`);
  const buf = Buffer.from(await res.arrayBuffer());
  if (buf.length > 200_000) loi(`ảnh đại diện ${id} quá lớn (${buf.length} byte)`);
  const ext = buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) ? 'png'
    : buf[0] === 0xff && buf[1] === 0xd8 ? 'jpg' : loi(`ảnh đại diện ${id} không phải PNG/JPEG`);
  writeFileSync(join(ANH, `${id}.${ext}`), buf);
  return `${id}.${ext}`;
}

async function main() {
  const check = process.argv.includes('--check');
  const [goc, lotus, dsPhienBan] = await Promise.all([contributors(REPO_GOC), contributors(REPO), phienBan()]);

  const commitGoc = new Map(goc.map((c) => [c.login.toLowerCase(), c.commit]));
  // Phần riêng của lotus-share (xem đầu tệp): trừ commit thừa hưởng từ repo gốc.
  const rieng = lotus
    .map((c) => ({ ...c, commit: c.commit - (commitGoc.get(c.login.toLowerCase()) ?? 0) }))
    .filter((c) => c.commit > 0);

  const chu = rieng.filter((c) => CHU_DU_AN.includes(c.login.toLowerCase()));
  const tacGiaGoc = goc.find((c) => c.login === TAC_GIA_GOC) || loi(`không thấy ${TAC_GIA_GOC} trong contributors repo gốc`);
  const nguoi = (/** @type {Contrib[]} */ ds) => ds.filter(laNguoi).sort((a, b) => b.commit - a.commit || a.login.localeCompare(b.login));
  const dongGopGoc = nguoi(goc).filter((c) => c.login !== TAC_GIA_GOC);
  const dongGopLotus = nguoi(rieng);

  // Mỗi người MỘT lần (người góp ở cả hai repo chỉ tải tên/ảnh một lần, chỉ đếm một lần trong N).
  /** @type {Map<string, HoSo>} */
  const hoSo = new Map();
  for (const c of [tacGiaGoc, ...dongGopGoc, ...dongGopLotus]) hoSo.set(c.login, { id: c.id, ten: '', anh: '' });
  if (!check) mkdirSync(ANH, { recursive: true });
  await songSong([...hoSo], async ([login, h]) => {
    h.ten = await tenHienThi(login);
    h.anh = check ? '' : await taiAnh(h.id);
  });
  /** @param {Contrib} c */
  const the = (c) => {
    const h = /** @type {HoSo} */ (hoSo.get(c.login));
    // hoSo = `html_url` GitHub trả (người đóng góp bên thứ ba; tài khoản của hệ đã lọc ở BO_QUA, src/lib/ban-quyen.ts kiểm lại).
    return { login: c.login, ten: h.ten, commit: c.commit, anh: h.anh, hoSo: c.hoSo };
  };

  /** @type {Record<string, unknown>} */
  const noiDung = {
    nguon: 'GitHub REST /repos/{owner}/{repo}/contributors + /releases; website/scripts/ban-quyen-github.mjs',
    tacGia: { ten: 'TsuMIND', commit: chu.reduce((s, c) => s + c.commit, 0) },
    dongTacGia: { repo: REPO_GOC, ...the(tacGiaGoc) },
    // N trong "Tác giả: TsuMIND + N người đóng góp" = mọi người KHÁC chủ dự án, đếm cả repo gốc (kể cả tác giả gốc).
    soContributors: hoSo.size,
    contributors: [
      // `nhom` thay tên repo: trang không in địa chỉ GitHub của hệ (PRODUCT_POLICY 3.10).
      { nhom: 'localsend', ds: dongGopGoc.map(the) },
      { nhom: 'lotus-share', ds: dongGopLotus.map(the) },
    ],
    phienBan: dsPhienBan,
  };

  // Đọc thẳng, bắt ENOENT - không kiểm existsSync trước (tránh kiểm-rồi-dùng, CodeQL js/file-system-race).
  let cu = null;
  try {
    cu = JSON.parse(readFileSync(OUT, 'utf8'));
  } catch (e) {
    if ((/** @type {NodeJS.ErrnoException} */ (e)).code !== 'ENOENT') throw e;
  }
  const boNgay = (/** @type {unknown} */ o) => (o ? JSON.stringify({ ...(/** @type {object} */ (o)), chupNgay: undefined }, (k, v) => (k === 'anh' ? undefined : v)) : '');
  const giongCu = boNgay(cu) === boNgay(noiDung);
  console.log(`N = ${noiDung.soContributors}; repo gốc ${dongGopGoc.length} (+ tác giả gốc), ${REPO} ${dongGopLotus.length}; ${dsPhienBan.length} phiên bản`);
  console.log(`Riêng ${REPO}: ${dongGopLotus.map((c) => `${c.login} (${c.commit})`).join(', ') || '(không ai)'}`);
  console.log(`Contributors: ${[...hoSo.keys()].join(', ')}`);
  if (check) {
    if (!giongCu) {
      // Mã 3 riêng cho "lệch" (workflow mở issue); lỗi mạng/API vẫn là mã 1 (job đỏ, không mở issue nhầm).
      console.error('[ban-quyen-github] LỆCH: bản chụp src/data/ban-quyen.json khác GitHub - chạy lại không có --check');
      process.exit(3);
    }
    console.log('Bản chụp khớp GitHub.');
    return;
  }
  if (giongCu) {
    console.log('Không đổi - giữ nguyên tệp.');
  } else {
    noiDung.chupNgay = ngayVN(new Date().toISOString());
    writeFileSync(OUT, JSON.stringify({ chupNgay: noiDung.chupNgay, ...noiDung }, null, 2) + '\n');
    console.log(`Đã ghi ${OUT}`);
  }
  // Ảnh của người không còn trong danh sách: xoá (không giữ dữ liệu cá nhân thừa).
  const can = new Set([...hoSo.values()].map((h) => h.anh));
  for (const f of readdirSync(ANH)) if (!can.has(f)) rmSync(join(ANH, f));
}

await main();
