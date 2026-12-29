// Nội dung trang lấy trực tiếp từ các tệp .md của repo (một nguồn duy nhất cho tài liệu) và từ GitHub Releases lúc build.
import { readFileSync } from 'node:fs';
import { dirname, join, normalize } from 'node:path';
import { Marked } from 'marked';

export const SAN_PHAM = 'Lotus Share';
// Repo chỉ dùng ở lớp máy (gọi GitHub API lúc build, đích chuyển hướng /tai/*): trang KHÔNG dẫn tới GitHub của hệ
// (PRODUCT_POLICY 3.10, ADR-0036, HD-0220) - xem `laGithubCuaHe` + kiểm dist ở scripts/check-dist.mjs.
// GHLINK-MAY: GitHub REST API lúc build (bản phát hành mới nhất, tệp SHA256SUMS), không hiển thị
const REPO = 'tsumind-org/lotus-share';

/** Tài khoản/Org GitHub của hệ (PRODUCT_POLICY 3.10 điểm 1) - trang không được dẫn tới. */
export const CHU_HE = ['tsumind-org', 'tsudev-org', 'tsudev-tsudev', 'tsumind-tsudev', 'tsumind-dev', 'nguyentrangtinhsu', 'tsugamelabs', 'tsutmylink'];

/** URL trỏ tới GitHub của hệ (repo, Org, hồ sơ, raw, `<chủ>.github.io`)? Dùng lọc nội dung động (3.10 điểm 7a). */
export function laGithubCuaHe(href: string): boolean {
  let u: URL;
  try {
    u = new URL(href);
  } catch {
    return false;
  }
  const host = u.hostname.toLowerCase().replace(/\.$/, '').replace(/^www\./, '');
  let duong = u.pathname;
  try {
    duong = decodeURIComponent(duong);   // chữ mã hoá phần trăm (vd. %74 = t) không lách được bộ lọc
  } catch {
    /* mã hoá hỏng: xét nguyên văn */
  }
  const ds = duong.split('/').filter(Boolean).map((x) => x.toLowerCase());
  const laHe = (x: string | undefined) => CHU_HE.includes(x ?? '');
  if (host.endsWith('.github.io')) return laHe(host.slice(0, -'.github.io'.length));
  if (['github.com', 'github.dev', 'gist.github.com', 'raw.githubusercontent.com', 'codeload.github.com'].includes(host)) {
    return laHe(['orgs', 'sponsors', 'users'].includes(ds[0] ?? '') ? ds[1] : ds[0]);
  }
  if (host === 'api.github.com') return ['repos', 'orgs', 'users'].includes(ds[0] ?? '') && laHe(ds[1]);
  return false;
}

// Gốc repo: build chạy trong thư mục website/ (npm run build), nên gốc là thư mục cha.
const GOC = normalize(join(process.cwd(), '..'));

// Tên miền: một nguồn ten-mien.json ở gốc repo (phiếu 20261201-TMD1) - website, ứng dụng, CLI cùng đọc/đối chiếu.
const TEN_MIEN = JSON.parse(readFileSync(join(GOC, 'ten-mien.json'), 'utf8'));
/** Host chính của trang (canonical, og:url, sitemap). */
export const SITE: string = TEN_MIEN.trangSanPham;
/** Host cũ, vẫn phục vụ cùng nội dung tới TM11 (sau đó 301, trừ đường miễn trừ). Liên kết tới host này coi là nội bộ. */
export const SITE_CU: string = TEN_MIEN.trangSanPhamCu;
/** Trang chủ hệ sinh thái TsuMIND (chân trang: logo, điều khoản, quyền riêng tư). */
export const TRANG_HE_SINH_THAI: string = TEN_MIEN.heSinhThai;

/** Tệp .md của repo -> đường dẫn trên website. Tệp khác của repo: chỉ giữ chữ, không liên kết (không dẫn tới GitHub của hệ). */
export const TRANG_MD: Record<string, string> = {
  'README.md': '/',
  'SECURITY.md': '/security/',
  'docs/vi/KIEN-TRUC-BAO-MAT.md': '/security/architecture/',
  'CHANGELOG.md': '/changelog/',
  'NOTICE': '/license/#thong-bao-sua-doi',
  'LICENSE': '/license/#giay-phep-apache',
};

export function docTep(duongDan: string): string {
  return readFileSync(join(GOC, duongDan), 'utf8').replace(/^﻿/, '');
}

/** Slug kiểu GitHub: chữ thường, bỏ dấu câu, khoảng trắng -> "-" (giữ chữ có dấu tiếng Việt). */
export function slug(text: string): string {
  // Bỏ thẻ HTML lặp tới khi hết (một lượt có thể để lại thẻ ghép lồng như "<scr<b>ipt>")
  let s = text.toLowerCase().trim();
  for (let truoc = ''; truoc !== s; ) {
    truoc = s;
    s = s.replace(/<[^<>]*>/g, '');
  }
  return s.replace(/&[a-z#0-9]+;/g, '').replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-');
}

/** Đích của liên kết trong Markdown; `null` = chỉ giữ chữ (tệp repo chưa có trang, hoặc URL tới GitHub của hệ). */
function viTriLienKet(href: string, tepMd: string): string | null {
  if (/^https?:/i.test(href)) return laGithubCuaHe(href) ? null : href;
  if (/^(mailto:|#)/.test(href)) return href;
  const [duong = '', neo] = href.split('#', 2);
  const tuyetDoi = normalize(join(dirname(tepMd), decodeURI(duong))).replace(/\\/g, '/').replace(/\/$/, '');
  const trang = TRANG_MD[tuyetDoi];
  if (trang) return neo ? `${trang.split('#')[0]}#${neo}` : trang;
  return null;
}

/** Liên kết ngoài = http(s) tới host khác trang này (so hostname, không so chuỗi đầu: "lotus.tsumind.com.evil.example" là ngoài). */
export function laNgoai(href: string): boolean {
  if (!/^https?:/i.test(href)) return false;
  try {
    const host = new URL(href).hostname.toLowerCase();
    return host !== new URL(SITE).hostname && host !== new URL(SITE_CU).hostname;
  } catch {
    return true;   // URL hỏng: coi là ngoài (thêm rel="noopener noreferrer")
  }
}

const thoat = (s: string) => s.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');

/** Chuyển Markdown của repo sang HTML: sửa liên kết tương đối, thêm id cho tiêu đề, rel cho liên kết ngoài. */
export function renderMd(tepMd: string, opts: { boTieuDeDau?: boolean; md?: string; haCap?: number } = {}): { html: string; tieuDe: string } {
  let md = opts.md ?? docTep(tepMd);
  // Bỏ chú thích HTML (khối <!-- update ... --> của CHANGELOG, ghi chú nội bộ): không hiển thị, không cần gửi đi.
  md = md.replace(/<!--[\s\S]*?-->/g, '');
  const tieuDe = md.match(/^#\s+(.+)$/m)?.[1]?.trim() ?? '';
  if (opts.boTieuDeDau) md = md.replace(/^#\s+.+\n/m, '');
  const haCap = opts.haCap ?? 0;   // hạ cấp tiêu đề khi ghép tài liệu vào giữa trang
  const marked = new Marked({ gfm: true });
  marked.use({
    renderer: {
      heading({ tokens, depth }) {
        const text = this.parser.parseInline(tokens);
        const d = Math.min(depth + haCap, 6);
        return `<h${d} id="${slug(text)}">${text}</h${d}>\n`;
      },
      link({ href, title, tokens }) {
        const text = this.parser.parseInline(tokens);
        const dich = viTriLienKet(href, tepMd);
        if (dich === null) return text;
        const ngoai = laNgoai(dich) ? ' target="_blank" rel="noopener noreferrer"' : '';
        return `<a href="${thoat(dich)}"${title ? ` title="${thoat(title)}"` : ''}${ngoai}>${text}</a>`;
      },
      image({ href, title, text }) {
        const dich = viTriLienKet(href, tepMd);
        if (dich === null) return thoat(text);
        return `<img src="${thoat(dich)}" alt="${thoat(text)}"${title ? ` title="${thoat(title)}"` : ''} loading="lazy">`;
      },
    },
  });
  const html = (marked.parse(md, { async: false }) as string)
    .replace(/<table>/g, '<div class="bang" tabindex="0" role="region" aria-label="Bảng, cuộn ngang được"><table>')
    .replace(/<\/table>/g, '</table></div>')
    // Khối mã có thể cuộn ngang: cho nhận focus để cuộn bằng bàn phím (WCAG 2.1.1, axe scrollable-region-focusable)
    .replace(/<pre>/g, '<pre tabindex="0">')
    // Danh sách việc "- [ ]" của GFM ra ô chọn không nhãn (axe: label). Trang chỉ đọc: thay bằng ký hiệu + chữ ẩn.
    .replace(/<input checked="" disabled="" type="checkbox">/g, '<span aria-hidden="true">☑</span><span class="an-di">Đã xong:</span>')
    .replace(/<input disabled="" type="checkbox">/g, '<span aria-hidden="true">☐</span><span class="an-di">Chưa làm:</span>');
  return { html, tieuDe };
}

/** `soMuc` mục `## x.y.z` mới nhất của CHANGELOG. */
export function changelogMoiNhat(soMuc: number): string {
  const md = docTep('CHANGELOG.md');
  const dau = md.search(/^## \d/m);
  if (dau < 0) return '';
  return md.slice(dau).split(/^(?=## \d)/m).slice(0, soMuc).join('');
}

// ---------------------------------------------------------------------------------------------------------------
// Bản phát hành

/**
 * `url` = đường dẫn trên trang này (`/tai/tep/<tên>`, chuyển hướng 302 tới tệp đính kèm Release - PRODUCT_POLICY 3.10 điểm 4-5);
 * `urlGoc` = tệp trên GitHub, CHỈ dùng làm đích chuyển hướng (lớp máy), không bao giờ in ra trang.
 */
export interface TepTai { ten: string; url: string; urlGoc: string }
export interface GoiTai extends TepTai { nenTang: string; sha256: string; kichThuoc: number; loai: string }
export interface BanPhatHanh { tag: string; phienBan: string; ngay: string; goi: GoiTai[]; tepKiem: TepTai[] }

const TEN_TEP = /^[A-Za-z0-9._-]{1,200}$/;
/** Tệp đính kèm Release -> đường dẫn tải trên trang này. Tên lạ (ngoài [A-Za-z0-9._-]) ⇒ dừng build. */
function tepTai(a: { name: string; browser_download_url: string }): TepTai {
  if (!TEN_TEP.test(a.name)) throw new Error(`Tên tệp phát hành lạ: ${a.name}`);
  return { ten: a.name, url: `/tai/tep/${a.name}`, urlGoc: a.browser_download_url };
}

/**
 * Nền tảng theo tên tệp phát hành (release-lotus.yml). Từ 26.11.1801: <tên>_<phiên bản>_<os>-<arch>.<đuôi>
 * (VERSIONING v3), riêng AppImage giữ <tên>-<phiên bản>-linux-<x86-64|arm-64>.AppImage; bản đến 2.0.0-lotus.7:
 * <tên>-<phiên bản>-<os>-<x86-64|arm-64>.<đuôi>. Nhận cả hai khuôn. Thứ tự = thứ tự hiển thị.
 */
export const NEN_TANG: { ma: string; ten: string; mau: RegExp }[] = [
  // Bộ cài `-setup.exe` từ bản sau 1.18.2-lotus.4; bản cũ đặt tên bộ cài `-windows-x86-64.exe`, vẫn nhận.
  { ma: 'windows-x64', ten: 'Windows 10/11 (x64)', mau: /^lotus-share(-\d[^-]*-windows-x86-64|_\d[^_]*_windows-x64)(-setup)?\.(exe|zip|msix)$/ },
  { ma: 'windows-arm64', ten: 'Windows 11 trên ARM (ARM64)', mau: /^lotus-share(-\d[^-]*-windows-arm-64|_\d[^_]*_windows-arm64)(-setup)?\.(exe|zip|msix)$/ },
  { ma: 'linux-x64', ten: 'Linux x64', mau: /(-linux-x86-64|_linux-x64)\.(AppImage|deb|rpm|tar\.gz)$/ },
  { ma: 'linux-arm64', ten: 'Linux ARM64', mau: /(-linux-arm-64|_linux-arm64)\.(AppImage|deb|rpm|tar\.gz)$/ },
  { ma: 'android', ten: 'Android 7.0+', mau: /\.apk$/ },
  { ma: 'cli', ten: 'Dòng lệnh (CLI)', mau: /^lotus-share-cli[-_]/ },
];

function loaiGoi(ten: string): string {
  if (ten.endsWith('.exe')) return 'Bộ cài Windows';
  if (ten.endsWith('.msix')) return 'Gói MSIX';
  if (ten.endsWith('.zip')) return 'Bản di động (ZIP)';
  if (ten.endsWith('.AppImage')) return 'AppImage (chạy ngay, không cần cài)';
  if (ten.endsWith('.deb')) return 'Gói .deb (Debian, Ubuntu)';
  if (ten.endsWith('.rpm')) return 'Gói .rpm (Fedora, openSUSE)';
  if (ten.endsWith('.apk')) return ten.includes('universal') ? 'APK (mọi kiến trúc)' : `APK ${ten.match(/android-([^.]+)\.apk$/)?.[1] ?? ''}`;
  if (/^lotus-share-cli[-_]/.test(ten)) return ten.endsWith('.exe') ? 'CLI Windows' : 'CLI Linux';
  return 'Gói nén (tar.gz)';
}

let boNho: Promise<BanPhatHanh | null> | undefined;

/**
 * Bản phát hành mới nhất, lấy lúc build từ GitHub (SHA-256 từ các tệp *SHA256SUMS.txt).
 * Trả null khi repo chưa có bản phát hành nào (API trả 404): trang vẫn build và chỉ tới trang phát hành.
 * Lỗi mạng/API khác: dừng build, đừng đưa lên trang một danh sách tải sai.
 */
export function banMoiNhat(): Promise<BanPhatHanh | null> {
  boNho ??= (async () => {
    const headers: Record<string, string> = { Accept: 'application/vnd.github+json', 'User-Agent': 'lotus-share-website' };
    if (process.env.GITHUB_TOKEN) headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
    const res = await fetch(`https://api.github.com/repos/${REPO}/releases/latest`, { headers });
    if (res.status === 404) return null;
    if (!res.ok) throw new Error(`GitHub API ${res.status}`);
    const r = await res.json() as { tag_name: string; published_at: string; assets: { name: string; browser_download_url: string; size: number }[] };
    const bang = new Map<string, string>();
    const tepSums = r.assets.filter((a) => a.name.endsWith('SHA256SUMS.txt'));
    for (const s of tepSums) {
      const res2 = await fetch(s.browser_download_url);
      if (!res2.ok) throw new Error(`Tải ${s.name}: ${res2.status}`);
      for (const dong of (await res2.text()).split('\n')) {
        const m = dong.trim().match(/^([0-9a-fA-F]{64})\s+\*?(.+)$/);
        if (m?.[1] && m[2]) bang.set(m[2].trim(), m[1].toLowerCase());
      }
    }
    const goi: GoiTai[] = [];
    for (const nt of NEN_TANG) {
      for (const a of r.assets.filter((x) => nt.mau.test(x.name))) {
        goi.push({ ...tepTai(a), nenTang: nt.ma, sha256: bang.get(a.name) ?? '', kichThuoc: a.size, loai: loaiGoi(a.name) });
      }
    }
    return {
      tag: r.tag_name,
      phienBan: r.tag_name.replace(/^v/, ''),
      ngay: r.published_at.slice(0, 10).split('-').reverse().join('/'),
      goi,
      // Tệp để người dùng tự kiểm chứng: danh sách băm + gói chữ ký Sigstore (mục Kiểm tra của trang Tải về).
      tepKiem: r.assets.filter((a) => /SHA256SUMS\.txt(\.sigstore\.json)?$/.test(a.name)).map(tepTai),
    };
  })();
  return boNho;
}

// ---------------------------------------------------------------------------------------------------------------
// Tải nhanh: một nút cho mỗi hệ điều hành + đường dẫn ngắn cố định <SITE>/tai/<ma> (chuyển hướng 302 tới tệp
// của bản mới nhất, sinh lúc build vào dist/_redirects - xem pages/tai/chuyen-huong.txt.ts và scripts/tao-chuyen-huong.mjs).

export interface GoiNhanh { ma: string; nhan: string; moTa: string; goi: GoiTai }

const NHANH: { ma: string; nhan: string; moTa: string; mau: RegExp }[] = [
  { ma: 'windows', nhan: 'Windows 10/11', moTa: 'Bộ cài .exe (x64), tự mở tường lửa', mau: /^lotus-share(-\d[^-]*-windows-x86-64|_\d[^_]*_windows-x64)(-setup)?\.exe$/ },
  { ma: 'android', nhan: 'Android', moTa: 'APK (arm64, hầu hết điện thoại)', mau: /[-_]android-arm64(-v8a)?\.apk$/ },
  { ma: 'linux', nhan: 'Linux', moTa: 'AppImage x64, chạy ngay', mau: /-linux-x86-64\.AppImage$/ },
  { ma: 'windows-arm', nhan: 'Windows ARM64', moTa: 'Bộ cài .exe (ARM64)', mau: /^lotus-share(-\d[^-]*-windows-arm-64|_\d[^_]*_windows-arm64)(-setup)?\.exe$/ },
  { ma: 'android-universal', nhan: 'Android (máy cũ)', moTa: 'APK mọi kiến trúc', mau: /[-_]android-universal\.apk$/ },
  { ma: 'linux-arm', nhan: 'Linux ARM64', moTa: 'AppImage ARM64', mau: /-linux-arm-64\.AppImage$/ },
];

/** Gói khuyến nghị theo hệ điều hành, theo thứ tự hiển thị; bỏ qua mục bản phát hành không có tệp tương ứng. */
export function goiNhanh(ban: BanPhatHanh | null): GoiNhanh[] {
  if (!ban) return [];
  const out: GoiNhanh[] = [];
  for (const n of NHANH) {
    const goi = ban.goi.find((g) => n.mau.test(g.ten) && !/^lotus-share-cli[-_]/.test(g.ten));
    if (goi) out.push({ ma: n.ma, nhan: n.nhan, moTa: n.moTa, goi });
  }
  return out;
}
