"""Tạm: thử bản cầu nối Android (TM7b Android A) trên máy ảo."""
import http.server
import json
import os
import re
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET
from pathlib import Path

CU, MOI = "com.tsudev.lotusshare", "com.tsumind.lotusshare"
ANH = Path("anh")
ANH.mkdir(exist_ok=True)
hong = 0
buoc = 0
KHO = Path("t").resolve()
hien = "kho-B"
CAI = r"^(Install|Update|INSTALL|UPDATE)$"
HUY = r"^(Cancel|CANCEL)$"
yeu_cau: list[str] = []


class May(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path: str) -> str:
        return str(KHO / hien / path.lstrip("/"))

    def log_message(self, f: str, *a: object) -> None:
        yeu_cau.append(f"{hien} {f % a}")


threading.Thread(target=http.server.ThreadingHTTPServer(("127.0.0.1", 8099), May).serve_forever, daemon=True).start()


def adb(*a: str, kt: bool = False) -> str:
    try:
        r = subprocess.run(["adb", *a], capture_output=True, text=True, errors="replace", timeout=180)
    except subprocess.TimeoutExpired:
        return ""
    if kt and r.returncode:
        raise SystemExit(f"adb {' '.join(a)[:80]} lỗi: {(r.stdout + r.stderr)[-300:]}")
    return r.stdout


def sh(lenh: str) -> str:
    return adb("shell", lenh)


def kq(ok: object, ten: str) -> bool:
    global hong
    print(("ĐẠT    " if ok else "TRƯỢT  ") + ten, flush=True)
    hong += not ok
    if not ok:
        print("  màn hình:", [d[0][:90] for d in man()][:25], "| trên cùng:", tren_cung())
    chup(re.sub(r"\W+", "-", ten)[:50])
    return bool(ok)


def chup(ten: str) -> None:
    global buoc
    buoc += 1
    (ANH / f"{buoc:02d}-{ten}.png").write_bytes(subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True, timeout=60).stdout)


def man() -> list[tuple[str, int, int]]:
    for _ in range(3):
        sh("rm -f /data/local/tmp/ui.xml; uiautomator dump /data/local/tmp/ui.xml")
        try:
            goc = ET.fromstring(sh("cat /data/local/tmp/ui.xml"))
        except ET.ParseError:
            time.sleep(1)
            continue
        ds = []
        for n in goc.iter("node"):
            a = [int(v) for v in re.findall(r"-?\d+", n.get("bounds", ""))]
            nhan = " | ".join(v for v in (n.get("text"), n.get("content-desc")) if v)
            if nhan and len(a) == 4:
                ds.append((nhan, (a[0] + a[2]) // 2, (a[1] + a[3]) // 2))
        if ds:
            return ds
        time.sleep(1)
    return []


# Máy ảo đặt tiếng Anh: tìm cả nhãn tiếng Anh tương ứng trong tệp dịch.
SONG_NGU = {
    "Cần cập nhật Lotus Share": "Lotus Share needs an update",
    "Xuất dữ liệu": "Export data",
    "Cập nhật ngay": "Update now",
    "Thử lại": "Retry",
    "Cài bản mới": "Install new app",
    "Mở bản mới": "Open new app",
    "Gỡ bản cũ": "Remove old app",
    "không qua được phép kiểm": "The downloaded package failed the security check and was deleted. Your current version is unchanged.",
    "cài thành một ứng dụng mới": "From this version on, Lotus Share installs as a new app next to the one you are using. Favorite devices and settings do not move over by themselves: tap Export data first to save them to a file, then install the new app. Device name, PIN, network list and save folder are not in the file and must be set again in the new app; receive history cannot be moved, and devices that saved this one need to add it again.",
    "Bản mới đã có trên máy": "The new app is on this device. Open it, go to Settings > Back up to a file > Import and choose the exported file. Set your PIN and network list again if you use them, then come back here to remove the old app. If you have not exported your data yet, do so before removing it.",
    "Bạn đã huỷ cài đặt": "You cancelled the installation. Your current version is unchanged.",
    "không chính thức": "Unofficial version",
    "Bản cũ còn trên máy": "The old Lotus Share app is still installed",
    "Nhập dữ liệu": "Import data",
}


def hai_tieng(mau: str) -> str:
    for v, e in SONG_NGU.items():
        mau = mau.replace(v, f"(?:{v}|{re.escape(e)})")
    return mau


def cho(mau: str, giay: float = 30) -> tuple[int, int] | None:
    mau = hai_tieng(mau)
    het = time.time() + giay
    while time.time() < het:
        for nhan, x, y in man():
            if re.search(mau, nhan):
                return x, y
        time.sleep(0.5)
    return None


def cham(mau: str, giay: float = 30) -> bool:
    d = cho(mau, giay)
    if d is None:
        print(f"  không thấy {mau!r}; màn hình có: {[z[0][:60] for z in man()][:25]}")
        chup("khong-bam-duoc")
        raise SystemExit("TRƯỢT: dừng nhóm này, các bước sau phụ thuộc bước vừa rồi")
    sh(f"input tap {d[0]} {d[1]}")
    time.sleep(1)
    return True


def tren_cung() -> str:
    m = re.search(r"(?:topResumedActivity|ResumedActivity)[=:].*?(\S+/\S+)", sh("dumpsys activity activities"))
    return m[1] if m else ""


def cho_tren_cung(goi: str, giay: float = 20) -> bool:
    het = time.time() + giay
    while time.time() < het:
        if tren_cung().startswith(goi + "/"):
            return True
        time.sleep(0.5)
    return False


def co_goi(goi: str) -> bool:
    return f"package:{goi}\n" in sh(f"pm list packages {goi}").replace("\r", "")


def ma(goi: str) -> str:
    m = re.search(r"versionCode=(\d+)", sh(f"dumpsys package {goi}"))
    return m[1] if m else ""


def mo(goi: str = CU) -> None:
    sh(f"monkey -p {goi} -c android.intent.category.LAUNCHER 1")


def cong_mo() -> bool:
    return bool(re.search(r":D0AC [0-9A-F:]+ 0A", sh("cat /proc/net/tcp /proc/net/tcp6")))


KHOA = "Cần cập nhật Lotus Share"
XAC_NHAN = "cài thành một ứng dụng mới"
DA_CO = "Bản mới đã có trên máy"
BI_HUY = "Bạn đã huỷ cài đặt"

adb("root")
time.sleep(3)
adb("wait-for-device")
for k in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
    sh(f"settings put global {k} 0")
sh("settings put global verifier_verify_adb_installs 0; settings put global package_verifier_enable 0")
sh("svc power stayon true; logcat -G 8M; logcat -c")


NHAC = "Bản cũ còn trên máy"
BAN = "26122701"


def dung_ban(goi: str) -> bool:
    """--split-per-abi cộng tiền tố/hậu tố kiến trúc vào versionCode; so theo số build gốc."""
    return BAN in ma(goi)


def tep_cd(goi: str) -> str:
    return f"/data/data/{goi}/shared_prefs/FlutterSharedPreferences.xml"


def cai(tep: str, goi: str) -> None:
    adb("install", str(KHO / tep), kt=True)
    sh(f"appops set {goi} REQUEST_INSTALL_PACKAGES allow; pm grant {goi} android.permission.POST_NOTIFICATIONS")


def gieo() -> None:
    """Đặt giao diện tối và một thiết bị yêu thích vào bản cũ, như người dùng thật đã có dữ liệu."""
    mo(CU)
    cho(KHOA, 90)
    time.sleep(2)
    sh(f"am force-stop {CU}")
    xml = sh(f"cat {tep_cd(CU)}")
    may = json.dumps({"id": "thu-1", "fingerprint": "AB" * 32, "ip": "192.168.7.7", "port": 53420, "alias": "May thu nghiem", "customAlias": True})
    ds = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!" + json.dumps([may])
    xml = re.sub(r'\s*<string name="flutter\.ls_(theme|favorites)">.*?</string>', "", xml, flags=re.S)
    ds = ds.replace("&", "&amp;").replace('"', "&quot;")
    xml = xml.replace("</map>", f'    <string name="flutter.ls_theme">dark</string>\n    <string name="flutter.ls_favorites">{ds}</string>\n</map>')
    Path("cd.xml").write_text(xml)
    adb("push", "cd.xml", "/data/local/tmp/cd.xml", kt=True)
    sh(f"cat /data/local/tmp/cd.xml > {tep_cd(CU)}; rm /data/local/tmp/cd.xml")


def chuyen_doi() -> None:
    print("== 2701 -> bản mới: xuất, cài, nhập, gỡ")
    cai("A.apk", CU)
    gieo()
    mo(CU)
    kq(cho(KHOA, 90), "bản cũ khoá vì có bản mới")
    cham(r"^Cập nhật ngay$")
    kq(cho(XAC_NHAN, 90), "gói ký khoá mới được bản cũ nhận, dừng ở lời dặn")
    cham(r"^Xuất dữ liệu$")
    time.sleep(3)
    if cho(r"^(Allow|ALLOW)$", 3):
        cham(r"^(Allow|ALLOW)$", 3)
        time.sleep(2)
    tep = sh("cat /sdcard/Download/lotus-share-sao-luu-*.json")
    kq("May thu nghiem" in tep and '"dark"' in tep, "tệp xuất có thiết bị yêu thích và giao diện tối")
    cham(r"^Cài bản mới$")
    cham(CAI, 40)
    kq(cho(DA_CO, 90) and co_goi(MOI) and dung_ban(MOI), f"cài xong bản mới cạnh bản cũ ({ma(MOI)})")
    cham(r"^Mở bản mới$")
    kq(cho_tren_cung(MOI, 30), "mở đúng ứng dụng mới")
    if cho(r"^(Allow|ALLOW)$", 5):
        cham(r"^(Allow|ALLOW)$", 5)
    kq(cho(NHAC, 40), "ứng dụng mới nhắc bản cũ còn trên máy")
    kq(not cho("không chính thức", 1) and not cho(KHOA, 1), "ứng dụng mới không bị khoá, đúng chữ ký")
    cham(r"^Nhập dữ liệu$")
    cham(r"^Import$")
    time.sleep(4)
    chup("chon-tep")
    if not cho(r"lotus-share-sao-luu-", 6):
        cham(r"^Show roots$", 5)
        time.sleep(1)
        cham(r"^Downloads$", 10)
    cham(r"^lotus-share-sao-luu-", 15)
    time.sleep(5)
    cd = sh(f"cat {tep_cd(MOI)}")
    kq("May thu nghiem" in cd and re.search(r'ls_theme">dark<', cd), "dữ liệu đã sang ứng dụng mới")
    kq(cong_mo(), "ứng dụng mới nhận được tệp (cổng 53420 mở)")
    sh(f"am force-stop {MOI}")
    mo(MOI)
    kq(not cho(NHAC, 15), "mở lại thì không nhắc lần hai")
    kq(cho_tren_cung(MOI, 3), "ứng dụng mới vẫn chạy khi không nhắc")
    mo(CU)
    kq(cho(DA_CO, 60), "mở lại bản cũ thì vào thẳng bước đã có bản mới")
    cham(r"^Gỡ bản cũ$")
    cham(r"^(Uninstall|UNINSTALL)$", 20)
    cham(r"^(OK|Uninstall)$", 15)
    time.sleep(5)
    kq(not co_goi(CU) and co_goi(MOI), "gỡ đúng bản cũ, bản mới còn")


def go_ban_cu() -> None:
    print("== Gỡ bản cũ từ lời nhắc của ứng dụng mới")
    cai("A.apk", CU)
    cai("B.apk", MOI)
    mo(MOI)
    kq(cho(NHAC, 60), "thấy lời nhắc")
    cham(r"^Gỡ bản cũ$")
    time.sleep(3)
    kq("settings" in tren_cung().lower(), f"mở trang ứng dụng của Android: {tren_cung()}")
    cham(r"^(Uninstall|UNINSTALL)$", 20)
    cham(r"^(OK|Uninstall)$", 15)
    time.sleep(5)
    kq(not co_goi(CU) and co_goi(MOI), "gỡ đúng bản cũ")
    mo(MOI)
    kq(cho_tren_cung(MOI, 20) and not cho(NHAC, 5), "quay lại thì hộp thoại đã tự đóng")
    kq(cong_mo(), "ứng dụng mới vẫn nhận được tệp")


def goi_la() -> None:
    global hien
    print("== Gói lạ ở cả hai chiều")
    cai("A-la.apk", CU)
    cai("B.apk", MOI)
    mo(MOI)
    kq(cho_tren_cung(MOI, 30) and not cho(NHAC, 20), "gói mang tên cũ nhưng khoá lạ thì không nhắc")
    adb("uninstall", CU)
    adb("uninstall", MOI)
    cai("A.apk", CU)
    hien = "kho-B-la"
    mo(CU)
    cho(KHOA, 90)
    cham(r"^Cập nhật ngay$")
    kq(cho("không qua được phép kiểm", 60) and not co_goi(MOI), "gói tên mới ký khoá lạ bị từ chối")


def cap_nhat_ke() -> None:
    print("== Cập nhật kế tiếp trên tên gói mới")
    cai("N.apk", MOI)
    mo(MOI)
    kq(cho(KHOA, 90), "bản tên mới cũ hơn thì khoá")
    dau = f"grep ls_security_context {tep_cd(MOI)} | sha256sum"
    co = "ls_security_context" in sh(f"grep -o ls_security_context {tep_cd(MOI)}")
    truoc = sh(dau)
    cham(r"^Cập nhật ngay$")
    kq(cho(CAI, 90) and not cho(XAC_NHAN, 1), "màn xác nhận hiện, không có lời dặn đổi tên gói")
    cham(CAI)
    het = time.time() + 90
    while time.time() < het and not dung_ban(MOI):
        time.sleep(1)
    kq(dung_ban(MOI), f"cài đè xong: {ma(MOI)}")
    # Máy ảo chậm: Android có lúc phát MY_PACKAGE_REPLACED 15 giây sau khi cài xong; receiver còn kiểm lại tới giây thứ 6.
    dau_cho = time.time()
    while time.time() - dau_cho < 60 and "lotus_share_update" not in sh("dumpsys notification --noredact"):
        time.sleep(1)
    print(f"  chờ thông báo {time.time() - dau_cho:.0f} giây")
    time.sleep(8)
    if not tren_cung().startswith(MOI + "/"):
        kq("lotus_share_update" in sh("dumpsys notification --noredact"), "có thông báo để chạm")
        sh("cmd statusbar expand-notifications")
        time.sleep(2)
        for _ in range(3):
            cham("Đã cập nhật Lotus Share", 10)
            if cho_tren_cung(MOI, 8):
                break
    kq(cho_tren_cung(MOI, 20), "mở lại bản mới sau cập nhật")
    time.sleep(12)
    kq(not cho(KHOA, 3) and cong_mo(), "bản mới không khoá, nhận được tệp")
    kq(co and sh(dau) == truoc, "giữ nguyên danh tính máy")


{"chuyen-doi": chuyen_doi, "go-ban-cu": go_ban_cu, "goi-la": goi_la, "cap-nhat-ke": cap_nhat_ke}[os.environ["NHOM"]]()

nk = sh("logcat -d")
(ANH / "logcat.txt").write_text(nk)
loi = [z for z in nk.splitlines() if "FATAL EXCEPTION" in z or ("AndroidRuntime" in z and "lotusshare" in z) or ("flutter" in z and "Unhandled" in z)]
kq(not loi, f"nhật ký không có lỗi sập {loi[:4]}")
print("\n".join(yeu_cau))
print("KẾT QUẢ:", f"TRƯỢT {hong}" if hong else "ĐẠT")
sys.exit(1 if hong else 0)
