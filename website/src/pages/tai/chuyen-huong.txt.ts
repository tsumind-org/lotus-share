// Danh sách chuyển hướng /tai/<ma> (tải nhanh) và /tai/tep/<tên> (mọi tệp, kể cả SHA256SUMS) -> tệp của bản mới nhất, định dạng _redirects của Cloudflare. scripts/tao-chuyen-huong.mjs
// chuyển tệp này thành dist/_redirects sau khi build (Astro không sinh được tệp bắt đầu bằng "_").
import { banMoiNhat, goiNhanh } from '../../lib/noi-dung';

// Bản Android cuối mang tên gói cũ: bản 26.11.1901 trở về trước không xuất được dữ liệu, phải cài đè bản này rồi mới chuyển sang tên gói
// mới (trang Tải về, mục Chuyển từ bản 26.12.2701 trở về trước). Cố định, không theo bản mới nhất.
const ANDROID_CHUYEN_TIEP =
  '/tai/android-chuyen-tiep https://github.com/tsumind-org/lotus-share/releases/download/v26.12.2701/lotus-share_26.12.2701_android-universal.apk 302';

export async function GET() {
  const ban = await banMoiNhat();
  // Trang chỉ in đường dẫn trên miền này; đích GitHub (urlGoc) chỉ nằm ở _redirects (PRODUCT_POLICY 3.10 điểm 2, 4).
  const tep = ban ? [...ban.goi, ...ban.tepKiem] : [];
  const dong = [
    ANDROID_CHUYEN_TIEP,
    ...goiNhanh(ban).map((n) => `/tai/${n.ma} ${n.goi.urlGoc} 302`),
    ...tep.map((t) => `${t.url} ${t.urlGoc} 302`),
  ];
  return new Response(dong.join('\n') + '\n', { headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
}
