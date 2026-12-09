// Đọc + kiểm bản chụp src/data/ban-quyen.json (sinh bằng scripts/ban-quyen-github.mjs, phiếu 20261125-BQ1; mẫu tsutramon).
// Kiểm lúc build: tệp hỏng hoặc thiếu ảnh ⇒ build THẤT BẠI, không ra trang thiếu ghi công.
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import duLieu from '../data/ban-quyen.json';

interface Nguoi { login: string; ten: string; commit: number; anh: string }
interface PhienBan { tag: string; ngay: string; url: string; moiNhat: boolean; thuNghiem: boolean }

const LOGIN_RE = /^[A-Za-z0-9][A-Za-z0-9-]{0,38}$/;
const ANH_RE = /^\d+\.(png|jpg)$/;

function kiemNguoi(n: Nguoi): Nguoi {
  if (!LOGIN_RE.test(n.login) || !ANH_RE.test(n.anh) || !Number.isInteger(n.commit) || n.commit < 1) {
    throw new Error(`ban-quyen.json: mục contributor không hợp lệ (${n.login})`);
  }
  if (!existsSync(join(process.cwd(), 'public', 'ban-quyen', 'anh', n.anh))) {
    throw new Error(`ban-quyen.json: thiếu ảnh public/ban-quyen/anh/${n.anh} (${n.login})`);
  }
  return n;
}

const dongTacGia = { ...kiemNguoi(duLieu.dongTacGia), repo: duLieu.dongTacGia.repo };
const nhom = duLieu.contributors.map((g) => ({ repo: g.repo, ds: g.ds.map(kiemNguoi) }));
const soKhac = new Set([dongTacGia.login, ...nhom.flatMap((g) => g.ds.map((n) => n.login))]).size;
if (soKhac !== duLieu.soContributors) throw new Error(`ban-quyen.json: soContributors ${duLieu.soContributors} ≠ ${soKhac}`);
const phienBan: PhienBan[] = duLieu.phienBan;
if (phienBan.filter((p) => p.moiNhat).length !== 1) throw new Error('ban-quyen.json: phải có đúng một bản mới nhất');
for (const p of phienBan) {
  if (!/^\d{2}\/\d{2}\/\d{4}$/.test(p.ngay) || !p.url.startsWith('https://github.com/tsumind-org/lotus-share/releases/tag/')) {
    throw new Error(`ban-quyen.json: phiên bản không hợp lệ (${p.tag})`);
  }
}

export const banQuyen = {
  chupNgay: duLieu.chupNgay,
  tacGia: duLieu.tacGia,
  dongTacGia,
  soContributors: duLieu.soContributors,
  nhom,
  phienBan,
};
