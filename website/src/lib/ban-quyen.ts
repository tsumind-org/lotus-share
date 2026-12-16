// Đọc + kiểm bản chụp src/data/ban-quyen.json (sinh bằng scripts/ban-quyen-github.mjs, phiếu 20261125-BQ1; mẫu tsutramon).
// Kiểm lúc build: tệp hỏng hoặc thiếu ảnh ⇒ build THẤT BẠI, không ra trang thiếu ghi công.
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import duLieu from '../data/ban-quyen.json';
import { CHU_HE, laGithubCuaHe } from './noi-dung';

interface Nguoi { login: string; ten: string; commit: number; anh: string; hoSo: string }
interface PhienBan { tag: string; ngay: string; moiNhat: boolean; thuNghiem: boolean }

const LOGIN_RE = /^[A-Za-z0-9][A-Za-z0-9-]{0,38}$/;
const ANH_RE = /^\d+\.(png|jpg)$/;

function kiemNguoi(n: Nguoi): Nguoi {
  if (!LOGIN_RE.test(n.login) || !ANH_RE.test(n.anh) || !Number.isInteger(n.commit) || n.commit < 1) {
    throw new Error(`ban-quyen.json: mục contributor không hợp lệ (${n.login})`);
  }
  // Hồ sơ là dữ liệu động (PRODUCT_POLICY 3.10 điểm 7a): đúng hồ sơ GitHub của chính login đó và KHÔNG phải tài khoản của hệ.
  const hoSo = /^https:\/\/github\.com\/([A-Za-z0-9-]{1,39})$/.exec(n.hoSo);
  if (hoSo?.[1]?.toLowerCase() !== n.login.toLowerCase() || laGithubCuaHe(n.hoSo)) {
    throw new Error(`ban-quyen.json: hồ sơ không hợp lệ hoặc là tài khoản của hệ (${n.login})`);
  }
  if (!existsSync(join(process.cwd(), 'public', 'ban-quyen', 'anh', n.anh))) {
    throw new Error(`ban-quyen.json: thiếu ảnh public/ban-quyen/anh/${n.anh} (${n.login})`);
  }
  return n;
}

const dongTacGia = { ...kiemNguoi(duLieu.dongTacGia), repo: duLieu.dongTacGia.repo };
const nhom = duLieu.contributors.map((g) => ({ nhom: g.nhom, ds: g.ds.map(kiemNguoi) }));
if (nhom.map((g) => g.nhom).join(',') !== 'localsend,lotus-share') throw new Error('ban-quyen.json: nhóm người đóng góp phải là localsend, lotus-share');
const [chuGoc = '', tenGoc] = dongTacGia.repo.split('/');
if (!tenGoc || CHU_HE.includes(chuGoc.toLowerCase())) throw new Error('ban-quyen.json: đồng tác giả phải là repo bên thứ ba');
const soKhac = new Set([dongTacGia.login, ...nhom.flatMap((g) => g.ds.map((n) => n.login))]).size;
if (soKhac !== duLieu.soContributors) throw new Error(`ban-quyen.json: soContributors ${duLieu.soContributors} ≠ ${soKhac}`);
const phienBan: PhienBan[] = duLieu.phienBan;
if (phienBan.filter((p) => p.moiNhat).length !== 1) throw new Error('ban-quyen.json: phải có đúng một bản mới nhất');
for (const p of phienBan) {
  if (!/^\d{2}\/\d{2}\/\d{4}$/.test(p.ngay) || !/^[A-Za-z0-9._-]{1,40}$/.test(p.tag)) {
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
