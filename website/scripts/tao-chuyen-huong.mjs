// Sinh dist/_redirects từ dist/tai/chuyen-huong.txt (xem src/pages/tai/chuyen-huong.txt.ts) rồi xóa tệp trung gian.
// Chỉ nhận dòng "/tai/<ma>|/tai/tep/<tên> https://github.com/tsumind-org/lotus-share/releases/download/... 302": không để lọt chuyển
// hướng mở tới tên miền khác.
import { existsSync, readFileSync, rmdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { DONG_301 } from './duong-cu.mjs';

const dist = join(dirname(fileURLToPath(import.meta.url)), '../dist');
const nguon = join(dist, 'tai/chuyen-huong.txt');
if (!existsSync(nguon)) {
  console.error('Thiếu dist/tai/chuyen-huong.txt');
  process.exit(1);
}
const mau = /^\/tai\/(?:[a-z0-9-]+|tep\/[A-Za-z0-9._-]+) https:\/\/github\.com\/tsumind-org\/lotus-share\/releases\/download\/[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+ 302$/;
const dong = readFileSync(nguon, 'utf8').split('\n').filter(Boolean);
const sai = dong.filter((d) => !mau.test(d));
if (sai.length) {
  console.error(`Dòng chuyển hướng không hợp lệ:\n${sai.join('\n')}`);
  process.exit(1);
}
// Đường dẫn cũ của trang đứng đầu tệp: đích luôn là đường dẫn trên cùng miền (duong-cu.mjs).
writeFileSync(join(dist, '_redirects'), DONG_301.concat(dong).join('\n') + '\n');
rmSync(nguon);
try { rmdirSync(dirname(nguon)); } catch { /* thư mục còn tệp khác */ }
const nhanh = dong.map((d) => d.split(' ')[0] ?? '').filter((d) => !d.startsWith('/tai/tep/'));
console.log(`_redirects: ${DONG_301.length} dòng 301 cho đường dẫn cũ, ${dong.length} đường dẫn tải (tải nhanh: ${nhanh.join(', ') || 'chưa có bản phát hành'})`);
