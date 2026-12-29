// Giao diện của lotus.tsumind.com, cùng hợp đồng với tsumind.com (phiếu logs/handover/20261110-05 mục 3):
// localStorage "tsudev-theme" = light|dark|system; giá trị cũ "warm" đọc thành "light"; không có/không đọc được -> "system" (PRODUCT_POLICY mục 1.2).
// Nạp CHẶN trong <head>, sau <meta name="theme-color"> và trước stylesheet (không defer/async/module): đặt data-theme
// và màu thanh địa chỉ trước khung hình đầu, không nháy màu. Tệp tĩnh cùng nguồn nên CSP chỉ cần script-src 'self'.
(function () {
  'use strict';
  var KHOA = 'tsudev-theme';
  var LUA_CHON = ['light', 'dark', 'system'];
  var MAC_DINH = 'system';
  var NEN = { light: '#eef1f5', dark: '#0a0a0a' };   // --bg-base của .standards/tokens/tokens.css (lớp nền chung)
  var goc = document.documentElement;
  /** @type {MediaQueryList | null} */
  var heThong = null;
  try { heThong = window.matchMedia('(prefers-color-scheme: dark)'); } catch (e) { heThong = null; }
  /** @type {string | null} */
  var trongPhien = null;   // localStorage hỏng (chặn cookie, iframe sandbox): vẫn đổi được cho lần xem này

  function docLuaChon() {
    if (trongPhien) return trongPhien;
    try {
      var v = window.localStorage.getItem(KHOA);
      if (v === 'warm') return 'light';   // chế độ Ấm đã bỏ: người từng chọn Ấm muốn nền sáng
      return v !== null && LUA_CHON.indexOf(v) >= 0 ? v : MAC_DINH;
    } catch (e) {
      return MAC_DINH;
    }
  }
  /** @param {string} chon */
  function giai(chon) {
    return chon === 'system' ? (heThong && heThong.matches ? 'dark' : 'light') : chon;
  }
  function dongBoMauThanh() {
    var metas = document.querySelectorAll('meta[name="theme-color"]');
    var nen = /** @type {Record<string, string | undefined>} */ (NEN)[goc.getAttribute('data-theme') || ''] || NEN.dark;
    for (var i = 0; i < metas.length; i++) { var m = metas[i]; if (m) m.setAttribute('content', nen); }
  }
  function dongBoNut() {
    var chon = goc.getAttribute('data-theme-chon');
    var nut = /** @type {NodeListOf<HTMLElement>} */ (document.querySelectorAll('[data-chon-giao-dien]'));
    for (var i = 0; i < nut.length; i++) {
      var n = nut[i];
      if (!n) continue;
      var dang = n.getAttribute('data-chon-giao-dien') === chon;
      n.setAttribute('aria-checked', dang ? 'true' : 'false');
      n.tabIndex = dang ? 0 : -1;   // radiogroup: chỉ nút đang chọn nằm trong thứ tự Tab
    }
  }
  /** @param {string} chon */
  function apDung(chon) {
    goc.setAttribute('data-theme', giai(chon));
    goc.setAttribute('data-theme-chon', chon);
    dongBoMauThanh();
    dongBoNut();
  }
  /** @param {string} gt */
  function chon(gt) {
    trongPhien = null;
    try { window.localStorage.setItem(KHOA, gt); } catch (e) { trongPhien = gt; }
    apDung(gt);
  }

  apDung(docLuaChon());

  if (heThong) {
    var khiHeThongDoi = function () { if (goc.getAttribute('data-theme-chon') === 'system') apDung('system'); };
    if (heThong.addEventListener) heThong.addEventListener('change', khiHeThongDoi);
    else if (heThong.addListener) heThong.addListener(khiHeThongDoi);
  }
  window.addEventListener('storage', function (/** @type {StorageEvent} */ e) { if (e.key === KHOA) { trongPhien = null; apDung(docLuaChon()); } });

  function ganNut() {
    dongBoMauThanh();
    var nhom = document.getElementById('giao-dien');
    if (!nhom) return;
    var nut = Array.prototype.slice.call(nhom.querySelectorAll('[data-chon-giao-dien]'));
    nhom.hidden = false;   // không JavaScript thì bộ chọn không làm được gì: chỉ hiện khi script chạy
    dongBoNut();
    nut.forEach(function (n, i) {
      n.addEventListener('click', function () { chon(n.getAttribute('data-chon-giao-dien')); });
      n.addEventListener('keydown', function (/** @type {KeyboardEvent} */ e) {
        // radiogroup: mũi tên chọn luôn nút kế bên (vòng quanh), như tsumind.com
        var buoc = e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : 0;
        if (!buoc) return;
        e.preventDefault();
        var den = nut[(i + buoc + nut.length) % nut.length];
        chon(den.getAttribute('data-chon-giao-dien'));
        den.focus();
      });
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ganNut);
  else ganNut();

  // Nhận diện thiết bị cho nút tải (Phase WEB1, phiếu HD-0290), dùng chung cho trang chủ và /download/. Chạy trong <head> nên CSS chọn đúng
  // khối ngay khung hình đầu. Kết quả chỉ nằm ở thuộc tính data-thiet-bi của <html>: không lưu, không gửi đi đâu.
  // Không chắc thì trả 'khong-ro' để trang hiện thẻ chọn, không đoán.
  function nhanDien() {
    var ua = navigator.userAgent;
    var cham = navigator.maxTouchPoints || 0;
    if (/Windows Phone|Tizen|SMART-TV|SmartTV|Web0S|PlayStation|Xbox|Nintendo/i.test(ua)) return 'khong-ro';
    if (/iPhone|iPod|iPad/.test(ua)) return 'iphone';
    if (/Macintosh/.test(ua)) return cham > 1 ? 'iphone' : 'mac';   // iPad báo mình là máy Mac nhưng có cảm ứng đa điểm
    if (/Android/.test(ua)) return 'android';
    if (/CrOS/.test(ua)) return 'khac';
    var win = ua.match(/Windows NT (\d+)/);
    if (win) return Number(win[1]) < 10 ? 'khac' : /ARM64|aarch64/i.test(ua) ? 'windows-arm' : 'windows';
    if (/Linux/.test(ua)) {
      var chinhLaTay = false;
      try { chinhLaTay = window.matchMedia('(pointer: coarse)').matches; } catch (e) { chinhLaTay = false; }
      if (chinhLaTay) return 'khong-ro';   // điện thoại Android bật "Trang web cho máy tính" cũng báo Linux
      if (/aarch64|arm64/i.test(ua)) return 'linux-arm';
      return /x86_64|amd64/i.test(ua) ? 'linux' : 'khong-ro';
    }
    return 'khong-ro';
  }
  var daTuChon = false;
  /** @param {string} may */
  function datThietBi(may) {
    // Bản phát hành không có gói ARM riêng: Windows 11 trên ARM chạy được bộ cài thường; Linux trên ARM thì không.
    var thieu = document.readyState !== 'loading' && document.getElementById('may') && !document.getElementById('tai-' + may);
    if (thieu && may === 'windows-arm') may = 'windows';
    else if (thieu && may === 'linux-arm') may = 'khac';
    goc.setAttribute('data-thiet-bi', may);
  }
  // Máy đang mở trang (data-may-that) khác khối đang xem (data-thiet-bi, đổi khi bấm thẻ chọn).
  var mayThat = nhanDien();
  /** @param {string} may */
  function datMayThat(may) {
    mayThat = may;
    goc.setAttribute('data-may-that', may);
    if (!daTuChon) datThietBi(may);
  }
  datMayThat(mayThat);
  if (/Zalo|FBAN|FBAV|FB_IAB|Instagram|Messenger|TikTok|musical_ly|Bytedance/i.test(navigator.userAgent)) goc.setAttribute('data-trong-app', '');
  // Trình duyệt nhân Chromium giấu chip ARM trong userAgent; hỏi thêm rồi mới đổi khối.
  (function () {
    var may = mayThat;
    var uaData = /** @type {any} */ (navigator).userAgentData;
    if ((may !== 'windows' && may !== 'linux') || !uaData || !uaData.getHighEntropyValues) return;
    try {
      uaData.getHighEntropyValues(['architecture', 'bitness']).then(function (/** @type {{architecture?: string, bitness?: string}} */ v) {
        if (v.architecture !== 'arm') return;
        datMayThat(may === 'linux' && v.bitness !== '64' ? 'khong-ro' : may + '-arm');   // không có gói Linux ARM 32-bit
      }, function () {});
    } catch (e) { /* tiện ích chống theo dõi thay hàm này: giữ kết quả từ userAgent */ }
  })();

  // Trang Tải về: thẻ chọn máy (#tai-<máy>) đổi khối; liên kết neo tới nội dung trong mục đóng thì mở mục đó.
  function theoNeo() {
    var neo = '';
    try { neo = decodeURIComponent(window.location.hash.slice(1)); } catch (e) { return; }
    if (!neo && daTuChon) {   // bấm Back về trang chưa chọn thẻ
      daTuChon = false;
      datThietBi(mayThat);
    }
    var dich = neo ? document.getElementById(neo) : null;
    if (!dich) return;
    if (dich.hasAttribute('data-may')) {
      daTuChon = true;
      datThietBi(dich.getAttribute('data-may') || 'khong-ro');
    }
    /** @type {HTMLElement | null} */
    var cha = dich;
    while (cha) {
      if (cha instanceof HTMLDetailsElement) cha.open = true;
      cha = cha.parentElement;
    }
    dich.scrollIntoView();
  }
  function ganTaiVe() {
    if (!document.getElementById('may')) return;
    datThietBi(goc.getAttribute('data-thiet-bi') || 'khong-ro');
    theoNeo();
    window.addEventListener('hashchange', theoNeo);
    // Bấm lại đúng liên kết đang ở thanh địa chỉ thì không có hashchange.
    document.addEventListener('click', function (e) {
      var a = e.target instanceof Element ? e.target.closest('a[href^="#"]') : null;
      if (a && a.getAttribute('href') === window.location.hash) theoNeo();
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ganTaiVe);
  else ganTaiVe();

  // Nút "Chép" ở khối "Cài bằng lệnh": gắn ở đây vì theme.js là script DUY NHẤT của site.
  function ganNutChep() {
    Array.prototype.slice.call(document.querySelectorAll('[data-chep]')).forEach(function (n) {
      n.addEventListener('click', function () {
        var chu = n.querySelector('[aria-live]');
        if (!navigator.clipboard) return;   // không có clipboard: giá trị vẫn hiện để chép tay
        navigator.clipboard.writeText(n.getAttribute('data-chep') || '').then(function () {
          if (!chu) return;
          chu.textContent = 'Đã chép';
          setTimeout(function () { chu.textContent = 'Chép'; }, 1800);
        }, function () {});
      });
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ganNutChep);
  else ganNutChep();
})();
