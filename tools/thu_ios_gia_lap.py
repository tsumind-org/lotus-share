#!/usr/bin/env python3
"""Thử app trên một máy giả lập iOS: khởi động, gửi/nhận hai chiều với lotus-share-cli, chụp các màn chính.

    thu_ios_gia_lap.py <udid> <Runner.app> <lotus-share-cli> <thư mục kết quả>

App phải dựng bằng `-t thu/gui_nhan.dart`. Máy giả lập dùng chung mạng với máy chạy nên app giữ cổng 53420, CLI dùng cổng khác.
`--linux <app>` thay `<udid> <Runner.app>` để thử kịch bản với bản Linux trên máy phát triển.
"""

from __future__ import annotations

import hashlib
import os
import pathlib
import pty
import select
import shutil
import socket
import subprocess
import sys
import time
from collections.abc import Callable

BUNDLE_ID = "com.tsudev.lotusshare"
CONG_APP = 53420
KICH_THUOC = 20 * 1024 * 1024
TEN_NHAN = "Tệp nhận vào.bin"
TEN_GUI = "Tệp gửi đi.bin"
MAY_CLI = "May thu CI"


class Hong(Exception):
    """Phép thử không đạt."""


def chay(*lenh: str) -> str:
    return subprocess.run(lenh, check=True, stdout=subprocess.PIPE, text=True).stdout.strip()


def simctl(*lenh: str) -> str:
    return chay("xcrun", "simctl", *lenh)


def bam(tep: pathlib.Path) -> str:
    return hashlib.sha256(tep.read_bytes()).hexdigest()


class MayIos:
    def __init__(self, udid: str, app: str, ra: pathlib.Path) -> None:
        self.udid, self.ra = udid, ra
        simctl("boot", udid)
        simctl("bootstatus", udid, "-b")
        simctl("spawn", udid, "defaults", "write", "-g", "AppleLanguages", "-array", "vi")
        simctl("spawn", udid, "defaults", "write", "-g", "AppleLocale", "vi_VN")
        simctl("install", udid, app)
        kho = pathlib.Path(simctl("get_app_container", udid, BUNDLE_ID, "data"))
        self.thu = kho / "Library" / "thu"
        self.nhan = kho / "Documents"
        self.thu.mkdir(parents=True, exist_ok=True)

    def mo(self) -> None:
        nhat_ky = str((self.ra / "app.log").resolve())
        simctl("launch", f"--stdout={nhat_ky}", f"--stderr={nhat_ky}", self.udid, BUNDLE_ID)

    def con_chay(self) -> bool:
        return f"UIKitApplication:{BUNDLE_ID}" in simctl("spawn", self.udid, "launchctl", "list")

    def chup(self, ten: str) -> None:
        simctl("io", self.udid, "screenshot", str(self.ra / f"{ten}.png"))

    def giao_dien(self, sang_toi: str, co_chu: str) -> None:
        simctl("ui", self.udid, "appearance", sang_toi)
        simctl("ui", self.udid, "content_size", co_chu)

    def dong(self) -> None:
        with open(self.ra / "he-thong.log", "w", encoding="utf-8") as f:
            loc = 'process == "Runner"'
            subprocess.run(
                ["xcrun", "simctl", "spawn", self.udid, "log", "show", "--last", "10m", "--style", "compact", "--predicate", loc],
                stdout=f,
                check=False,
            )
        simctl("shutdown", self.udid)


class MayLinux:
    def __init__(self, app: str, ra: pathlib.Path) -> None:
        self.app, self.ra = app, ra
        nha = ra / "nha"
        shutil.rmtree(nha, ignore_errors=True)
        self.thu, self.nhan = nha / "thu", nha / "Downloads"
        self.thu.mkdir(parents=True)
        self.nhan.mkdir()
        self.moi_truong = {
            **os.environ,
            "HOME": str(nha),
            "LOTUS_THU": str(self.thu),
            "XDG_DATA_HOME": str(nha / "data"),
            "XDG_CONFIG_HOME": str(nha / "config"),
        }
        self.tien_trinh: subprocess.Popen[bytes] | None = None

    def mo(self) -> None:
        with open(self.ra / "app.log", "wb") as f:
            self.tien_trinh = subprocess.Popen([self.app], env=self.moi_truong, stdout=f, stderr=f)

    def con_chay(self) -> bool:
        return self.tien_trinh is not None and self.tien_trinh.poll() is None

    def chup(self, ten: str) -> None:
        subprocess.run(["import", "-window", "root", str(self.ra / f"{ten}.png")], check=False)

    def giao_dien(self, sang_toi: str, co_chu: str) -> None:
        pass

    def dong(self) -> None:
        if self.tien_trinh is not None:
            self.tien_trinh.terminate()


def cho(viec: str, dat: Callable[[], bool], giay: float) -> None:
    han = time.monotonic() + giay
    while not dat():
        if time.monotonic() > han:
            raise Hong(f"quá {giay:.0f} giây: {viec}")
        time.sleep(0.5)


def ra_lenh(may: MayIos | MayLinux, lenh: str, giay: float = 30) -> str:
    xong = may.thu / "xong"
    xong.unlink(missing_ok=True)
    tam = may.thu / "lenh.tam"
    tam.write_text(lenh, encoding="utf-8")
    tam.rename(may.thu / "lenh")
    cho(f"app làm lệnh '{lenh}'", xong.exists, giay)
    ket_qua = xong.read_text(encoding="utf-8")
    if not ket_qua.startswith("OK"):
        raise Hong(f"lệnh '{lenh}': {ket_qua}")
    return ket_qua[2:].strip()


# Cỡ chữ thường ở nền sáng và tối, cỡ chữ lớn của mục Trợ năng ở nền sáng.
KIEU = (("light", "large"), ("dark", "large"), ("light", "accessibility-large"))


def chup_moi_kieu(may: MayIos | MayLinux, ten: str) -> None:
    """Chụp màn đang hiện ở ba kiểu rồi trả về kiểu đầu."""
    for sang_toi, co_chu in KIEU:
        may.giao_dien(sang_toi, co_chu)
        time.sleep(1.5)
        may.chup(f"{ten}-{sang_toi}-{co_chu}")
    may.giao_dien(*KIEU[0])


def chup_ca_trang(may: MayIos | MayLinux, ten: str) -> None:
    """Chụp từ đầu tới cuối trang."""
    for doan in range(1, 25):
        time.sleep(1)
        may.chup(f"{ten}-{doan:02}")
        if ra_lenh(may, "cuon") == "HET":
            time.sleep(1)
            may.chup(f"{ten}-{doan + 1:02}-cuoi")
            return
    raise Hong(f"{ten}: cuộn mãi chưa tới cuối trang")


def thu_man_nhan(may: MayIos | MayLinux, cli: str, ra: pathlib.Path) -> None:
    """Màn hỏi nhận tệp: tắt lưu nhanh, CLI gửi, chụp, rồi từ chối."""
    ra_lenh(may, "luu-nhanh tat")
    vao = ra / "Tệp có tên khá dài để xem màn nhận hiển thị thế nào.txt"
    vao.write_text("thử", encoding="utf-8")
    nhat_ky = ra / "cli-gui-hoi.log"
    with open(nhat_ky, "wb") as f:
        gui = subprocess.Popen(
            [cli, "--alias", "May gui CI", "--port", str(CONG_APP + 2), "--khong-kiem-cap-nhat", "send", "--to", "127.0.0.1", str(vao)],
            stdout=f,
            stderr=subprocess.STDOUT,
            stdin=subprocess.DEVNULL,
        )
    try:
        cho("app hiện màn hỏi nhận tệp", lambda: gui.poll() is not None or ra_lenh(may, "dang-hoi") == "CO", 60)
        if gui.poll() is not None:
            raise Hong(f"CLI dừng trước khi app hỏi: {nhat_ky.read_text(encoding='utf-8', errors='replace')[-500:]}")
        chup_moi_kieu(may, "5-hoi-nhan")
        ra_lenh(may, "tu-choi")
        gui.wait(timeout=30)
    finally:
        if gui.poll() is None:
            gui.kill()
            gui.wait()
        vao.unlink()
    ra_lenh(may, "luu-nhanh bat")


def cong_mo() -> bool:
    with socket.socket() as s:
        s.settimeout(2)
        return s.connect_ex(("127.0.0.1", CONG_APP)) == 0


def cho_tep(tep: pathlib.Path, ma: str, viec: str) -> None:
    cho(viec, lambda: tep.exists() and tep.stat().st_size == KICH_THUOC and bam(tep) == ma, 60)


def cli_nhan(cli: str, dich: pathlib.Path, nhat_ky: pathlib.Path) -> tuple[int, int]:
    """Mở CLI ở chế độ chờ nhận trong một terminal giả. Trả về (pid, fd)."""
    pid, fd = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm-256color"
        os.execv(cli, [cli, "--alias", MAY_CLI, "--port", str(CONG_APP + 1), "--destination", str(dich), "--khong-kiem-cap-nhat"])
    os.set_blocking(fd, False)
    nhat_ky.write_bytes(b"")
    return pid, fd


def doc_cli(fd: int, nhat_ky: pathlib.Path) -> str:
    while select.select([fd], [], [], 0)[0]:
        try:
            du = os.read(fd, 65536)
        except OSError:
            break
        if not du:
            break
        with open(nhat_ky, "ab") as f:
            f.write(du)
    return nhat_ky.read_bytes().decode("utf-8", "replace")


def thu(may: MayIos | MayLinux, cli: str, ra: pathlib.Path) -> None:
    may.mo()
    cho("app mở cổng nhận tệp", cong_mo, 90)

    han = time.monotonic() + 30
    while True:
        try:
            ra_lenh(may, "san-sang")
            break
        except Hong:
            if time.monotonic() > han:
                raise
            time.sleep(1)
    may.chup("1-nhan")

    # CLI -> app
    vao = ra / TEN_NHAN
    vao.write_bytes(os.urandom(KICH_THUOC))
    # Máy giả lập vừa khởi động có khi trả lời chậm hơn cả lượt dò dài (5 giây) của CLI, nên thử lại khi CLI chưa tìm thấy máy.
    for lan in range(5):
        gui = subprocess.run(
            [cli, "--alias", "May gui CI", "--port", str(CONG_APP + 2), "--khong-kiem-cap-nhat", "send", "--to", "127.0.0.1", str(vao)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            stdin=subprocess.DEVNULL,
            timeout=120,
            check=False,
        )
        ket_qua = gui.stdout.decode("utf-8", "replace")
        (ra / f"cli-gui-{lan + 1}.log").write_bytes(gui.stdout)
        if gui.returncode == 0 or "Không tìm thấy thiết bị nhận" not in ket_qua:
            break
        time.sleep(5)
    if gui.returncode != 0:
        raise Hong(f"CLI gửi không được (mã {gui.returncode}): {ket_qua[-500:]}")
    cho_tep(may.nhan / TEN_NHAN, bam(vao), "app lưu tệp đúng SHA-256")
    print(f"ĐẠT: CLI -> app, {KICH_THUOC} byte, đúng SHA-256")
    may.chup("2-nhan-xong")

    # app -> CLI
    di = may.thu / TEN_GUI
    di.write_bytes(os.urandom(KICH_THUOC))
    dich = ra / "cli-nhan"
    shutil.rmtree(dich, ignore_errors=True)
    dich.mkdir()
    ra_lenh(may, "tab send")
    nhat_ky = ra / "cli-nhan.log"
    pid, fd = cli_nhan(cli, dich.resolve(), nhat_ky)
    try:
        xong = may.thu / "xong"
        xong.unlink(missing_ok=True)
        (may.thu / "lenh").write_text(f"gui {MAY_CLI}", encoding="utf-8")
        cho("app tìm thấy CLI và hỏi gửi", lambda: xong.exists() or "Y/N" in doc_cli(fd, nhat_ky), 120)
        if xong.exists():
            raise Hong(f"app không gửi được: {xong.read_text(encoding='utf-8')}")
        chup_moi_kieu(may, "3-cho-dong-y")
        os.write(fd, b"y")
        cho("app gửi xong", lambda: bool(doc_cli(fd, nhat_ky)) and xong.exists(), 120)
        if xong.read_text(encoding="utf-8") != "OK":
            raise Hong(f"app gửi lỗi: {xong.read_text(encoding='utf-8')}")
        cho_tep(dich / TEN_GUI, bam(di), "CLI lưu tệp đúng SHA-256")
        print(f"ĐẠT: app -> CLI, {KICH_THUOC} byte, đúng SHA-256")
        chup_moi_kieu(may, "4-gui-xong")
    finally:
        os.kill(pid, 15)
        os.waitpid(pid, 0)

    thu_man_nhan(may, cli, ra)

    # Máy giả lập không chặn mạng cục bộ: câu trả lời phải là "không bị chặn".
    if isinstance(may, MayIos) and ra_lenh(may, "quyen-mang") != "false":
        raise Hong("app báo nhầm là bị chặn mạng cục bộ")

    for sang_toi, co_chu in KIEU:
        may.giao_dien(sang_toi, co_chu)
        kieu = f"man-{sang_toi}-{co_chu}"
        for tab in ("receive", "send"):
            ra_lenh(may, f"tab {tab}")
            time.sleep(2)
            may.chup(f"{kieu}-{tab}")
        ra_lenh(may, "tab settings")
        chup_ca_trang(may, f"{kieu}-settings")
        for trang in ("lich-su", "gioi-thieu", "khac-phuc"):
            ra_lenh(may, f"trang {trang}")
            chup_ca_trang(may, f"{kieu}-{trang}")
        for hop in ("nhac-cap-nhat", "chan-mang"):
            ra_lenh(may, f"trang {hop}")
            time.sleep(1.5)
            may.chup(f"{kieu}-{hop}")

    if not may.con_chay():
        raise Hong("app đã thoát")
    loi = may.thu / "loi"
    if loi.exists():
        raise Hong(f"lỗi giao diện: {loi.read_text(encoding='utf-8')[:3000]}")
    nhat_ky_app = (ra / "app.log").read_text(encoding="utf-8", errors="replace")
    if "LOTUS_SHARE_INIT_ERROR: " in nhat_ky_app:
        raise Hong("app hiện màn hình lỗi khởi động")


def main() -> int:
    if len(sys.argv) != 5:
        print(__doc__)
        return 2
    may_id, app, cli, thu_muc = sys.argv[1:]
    ra = pathlib.Path(thu_muc)
    ra.mkdir(parents=True, exist_ok=True)
    may: MayIos | MayLinux = MayLinux(app, ra) if may_id == "--linux" else MayIos(may_id, app, ra)
    try:
        thu(may, os.path.abspath(cli), ra)
    except Hong as e:
        print(f"::error::{str(e).splitlines()[0]}")
        print(e)
        try:
            may.chup("luc-hong")
        except subprocess.CalledProcessError as loi:
            print(f"Không chụp được màn hình: {loi}")
        return 1
    finally:
        may.dong()
        for tep in (ra / TEN_NHAN, ra / "cli-nhan" / TEN_GUI):
            tep.unlink(missing_ok=True)
    print("ĐẠT tất cả")
    return 0


if __name__ == "__main__":
    sys.exit(main())
