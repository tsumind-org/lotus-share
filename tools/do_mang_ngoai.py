#!/usr/bin/env python3
"""Thử chế độ máy bay + đo đường mạng ra ngoài của CLI (NB1R, PRODUCT_POLICY.md mục 7, ADR-0008).

Dựng hai máy ảo mạng (network namespace) nối nhau bằng một dây mạng, KHÔNG có Internet. Gói gửi ra ngoài mạng nội bộ đi tới một
cổng mạng giả nên vẫn thấy được trên dây nhưng không tới đâu. Trên đó chạy lotus-share-cli thật, gửi tệp và văn bản rồi đối chiếu:

  1. Mất Internet vẫn gửi/nhận đủ, đúng SHA-256 (tìm máy theo tên và theo địa chỉ IP).
  2. Bật kiểm bản mới: gói ra ngoài chỉ là câu hỏi DNS cho máy chủ khai ở `update_hosts` của network-egress.json.
  3. Tắt kiểm bản mới (LOTUS_SHARE_KHONG_KIEM_CAP_NHAT): không gói nào ra ngoài.

Lượt 2 phải THẤY câu hỏi DNS; không thấy nghĩa là phép đo hỏng và lượt 3 vô nghĩa.

Chỉ chạy trên Linux. Không cần root nếu hệ thống cho user namespace; runner GitHub thì chạy bằng sudo.

    python3 -I tools/do_mang_ngoai.py target/debug/lotus-share-cli
"""

from __future__ import annotations

import hashlib
import ipaddress
import json
import os
import pty
import re
import select
import shutil
import signal
import socket
import struct
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

GOC = Path(__file__).resolve().parent.parent
MANG_LAN = (ipaddress.ip_network("10.77.0.0/24"), ipaddress.ip_network("fd77::/64"))
IP_A, IP_B = "10.77.0.1", "10.77.0.2"
DNS_GIA = "192.0.2.53"
MAC_GIA = "02:00:00:00:00:fe"
ANSI = re.compile(rb"\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07]*\x07")


def chay(*lenh: str) -> None:
    subprocess.run(lenh, check=True)


def ten_dns(goi: bytes) -> str:
    """Tên trong câu hỏi đầu tiên của gói DNS."""
    nhan: list[str] = []
    i = 12
    while i < len(goi) and goi[i] != 0:
        n = goi[i]
        nhan.append(goi[i + 1 : i + 1 + n].decode("ascii", "replace"))
        i += 1 + n
    return ".".join(nhan).lower()


def dich_ra_ngoai(khung: bytes) -> str | None:
    """Mô tả đích nếu khung Ethernet đi ra ngoài mạng nội bộ; None nếu ở trong mạng."""
    loai = struct.unpack("!H", khung[12:14])[0]
    ip = khung[14:]
    if loai == 0x0800:
        dich: ipaddress.IPv4Address | ipaddress.IPv6Address = ipaddress.IPv4Address(ip[16:20])
        giao_thuc, than = ip[9], ip[(ip[0] & 0x0F) * 4 :]
    elif loai == 0x86DD:
        dich = ipaddress.IPv6Address(ip[24:40])
        giao_thuc, than = ip[6], ip[40:]
    else:
        return None
    if dich.is_multicast:
        # Chỉ phạm vi link-local rời được máy mà không qua bộ định tuyến; phạm vi rộng hơn coi là ra ngoài.
        if isinstance(dich, ipaddress.IPv4Address):
            return None if dich in ipaddress.ip_network("224.0.0.0/24") else f"multicast {dich}"
        return None if (dich.packed[1] & 0x0F) <= 2 else f"multicast {dich}"
    if dich.is_link_local or str(dich) == "255.255.255.255" or any(dich in m for m in MANG_LAN):
        return None
    cong = struct.unpack("!H", than[2:4])[0] if giao_thuc in (6, 17) else 0
    if str(dich) == DNS_GIA and cong == 53 and giao_thuc == 17:
        return "dns " + ten_dns(than[8:])
    return f"ip {dich} giao thức {giao_thuc} cổng {cong}"


class BatGoi:
    """Ghi mọi khung trên dây nối hai máy."""

    def __init__(self, card: str) -> None:
        self.s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
        self.s.bind((card, 0))
        self.s.settimeout(0.2)
        self.ngoai: list[str] = []
        self.tong = 0
        self.dung = threading.Event()
        self.luong = threading.Thread(target=self._doc, daemon=True)
        self.luong.start()

    def _doc(self) -> None:
        while not self.dung.is_set():
            try:
                khung = self.s.recv(65535)
            except TimeoutError:
                continue
            self.tong += 1
            mo_ta = dich_ra_ngoai(khung)
            if mo_ta:
                self.ngoai.append(mo_ta)

    def ket_thuc(self) -> None:
        self.dung.set()
        self.luong.join()
        self.s.close()


class MayNhan:
    """lotus-share-cli chạy tương tác ở máy B, bấm Y khi có yêu cầu."""

    def __init__(self, lenh: list[str], moi_truong: dict[str, str]) -> None:
        self.ra = b""
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.execvpe(lenh[0], lenh, moi_truong)
        self.dung = threading.Event()
        self.luong = threading.Thread(target=self._doc, daemon=True)
        self.luong.start()

    def _doc(self) -> None:
        while not self.dung.is_set():
            if not select.select([self.fd], [], [], 0.2)[0]:
                continue
            try:
                self.ra += os.read(self.fd, 65536)
            except OSError:
                return

    def bam(self, phim: str) -> None:
        os.write(self.fd, phim.encode())

    def chu(self) -> str:
        return ANSI.sub(b"", self.ra).decode("utf-8", "replace")

    def tat(self) -> None:
        self.dung.set()
        self.luong.join()
        os.kill(self.pid, signal.SIGKILL)
        os.waitpid(self.pid, 0)
        os.close(self.fd)


def dung_mang(tam: Path) -> subprocess.Popen[bytes]:
    """Trả tiến trình giữ network namespace của máy B."""
    chay("mount", "--make-rprivate", "/")
    # Không để phân giải tên đi vòng qua systemd-resolved của máy thật (ổ cắm Unix không bị namespace mạng chặn).
    for dich, noi_dung in (
        ("/etc/resolv.conf", f"nameserver {DNS_GIA}\noptions timeout:1 attempts:1\n"),
        ("/etc/nsswitch.conf", "hosts: files dns\n"),
    ):
        tep = tam / Path(dich).name
        tep.write_text(noi_dung)
        chay("mount", "--bind", str(tep), os.path.realpath(dich))
    b = subprocess.Popen(["unshare", "-n", "sleep", "600"])
    goc = os.readlink("/proc/self/ns/net")
    for _ in range(100):
        if os.readlink(f"/proc/{b.pid}/ns/net") != goc:
            break
        time.sleep(0.05)
    else:
        raise SystemExit("Không tạo được network namespace cho máy B")
    chay("ip", "link", "add", "vA", "type", "veth", "peer", "name", "vB", "netns", str(b.pid))
    vao_b = ["nsenter", "-t", str(b.pid), "-n"]
    for vao, card, so in (([], "vA", 1), (vao_b, "vB", 2)):
        for lenh in (
            "link set lo up",
            f"addr add 10.77.0.{so}/24 dev {card}",
            f"addr add fd77::{so}/64 dev {card} nodad",
            f"link set {card} up",
            f"neigh add 10.77.0.254 lladdr {MAC_GIA} dev {card}",
            f"route add default via 10.77.0.254 dev {card}",
            f"-6 neigh add fd77::fe lladdr {MAC_GIA} dev {card}",
            f"-6 route add default via fd77::fe dev {card}",
        ):
            chay(*vao, "ip", *lenh.split())
    return b


def bam_tep(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def mot_luot(cli: Path, pid_b: int, tam: Path, kiem_ban_moi: bool) -> list[str]:
    """Gửi một tệp (tìm theo tên máy) và một văn bản (theo IP); trả danh sách đích ra ngoài."""
    tam.mkdir()
    goi = BatGoi("vA")
    nen = {"PATH": os.environ["PATH"], "TERM": "xterm-256color", "LANG": "C.UTF-8"}
    if not kiem_ban_moi:
        nen["LOTUS_SHARE_KHONG_KIEM_CAP_NHAT"] = "1"
    nhan_o = tam / "nhan"
    nhan_o.mkdir()
    for may in ("a", "b"):
        (tam / may).mkdir()
    env_a = {**nen, "HOME": str(tam / "a"), "XDG_CONFIG_HOME": str(tam / "a"), "LOTUS_SHARE_ALIAS": "May-A"}
    env_b = {**nen, "HOME": str(tam / "b"), "XDG_CONFIG_HOME": str(tam / "b"), "LOTUS_SHARE_ALIAS": "May-B"}
    tep = tam / "bao-cao.bin"
    tep.write_bytes(os.urandom(3 * 1024 * 1024 + 17))
    b = MayNhan(["nsenter", "-t", str(pid_b), "-n", str(cli), "--destination", str(nhan_o)], env_b)
    try:
        time.sleep(8)  # khởi động + hết thời hạn kiểm bản mới khi mất mạng
        for ten, tham_so in (("tệp theo tên máy", ["--to", "May-B", str(tep)]), ("văn bản theo IP", ["--to", IP_B, "--text", "xin chao"])):
            gui = subprocess.Popen([str(cli), "send", *tham_so], env=env_a, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            han = time.monotonic() + 60
            while gui.poll() is None and time.monotonic() < han:
                time.sleep(1.5)
                b.bam("y")
            if gui.poll() is None:
                gui.kill()
            ra = (gui.communicate()[0] or b"").decode("utf-8", "replace")
            if gui.returncode != 0:
                raise SystemExit(f"TRƯỢT: gửi {ten} khi mất Internet (mã {gui.returncode})\n--- máy gửi\n{ra}\n--- máy nhận\n{b.chu()[-3000:]}")
            print(f"  ĐẠT  gửi {ten}")
        den = [p for p in nhan_o.rglob("*") if p.is_file() and bam_tep(p) == bam_tep(tep)]
        if not den:
            raise SystemExit(f"TRƯỢT: tệp nhận được không khớp SHA-256: {list(nhan_o.rglob('*'))}")
        print("  ĐẠT  tệp nhận đúng SHA-256")
        if "xin chao" not in b.chu():
            raise SystemExit(f"TRƯỢT: máy nhận không hiện văn bản\n{b.chu()[-3000:]}")
        print("  ĐẠT  văn bản hiện ở máy nhận")
        time.sleep(1)
    finally:
        b.tat()
        goi.ket_thuc()
    if goi.tong < 100:
        raise SystemExit(f"TRƯỢT: chỉ ghi được {goi.tong} gói - phép đo hỏng")
    print(f"  Đã ghi {goi.tong} gói, {len(goi.ngoai)} gói ra ngoài: {sorted(set(goi.ngoai))}")
    return goi.ngoai


def tu_kiem_bo_do() -> None:
    """Gửi thử gói thẳng tới địa chỉ Internet (không qua DNS): bộ đo phải bắt được cả IPv4 và IPv6."""
    goi = BatGoi("vA")
    for ho, dich in ((socket.AF_INET, "198.51.100.9"), (socket.AF_INET6, "2001:db8::9")):
        with socket.socket(ho, socket.SOCK_DGRAM) as s:
            s.sendto(b"thu", (dich, 9))
    time.sleep(1)
    goi.ket_thuc()
    for dich in ("198.51.100.9", "2001:db8::9"):
        if not any(dich in n for n in goi.ngoai):
            raise SystemExit(f"TRƯỢT: bộ đo không bắt được gói thẳng tới {dich}: {goi.ngoai}")
    print("== Bộ đo bắt được gói thẳng tới IPv4 và IPv6 ngoài mạng")


def ben_trong(cli: Path) -> int:
    cho_phep = {"dns " + h for h in json.loads((GOC / "network-egress.json").read_text())["update_hosts"]}
    tam = Path(tempfile.mkdtemp(prefix="lotus-do-mang-"))
    b = dung_mang(tam)
    try:
        tu_kiem_bo_do()
        print("== Bật kiểm bản mới, không có Internet")
        co = set(mot_luot(cli, b.pid, tam / "bat", True))
        la = co - cho_phep
        if la:
            print(f"TRƯỢT: đường mạng ngoài network-egress.json: {sorted(la)}")
            return 1
        if not co:
            print("TRƯỢT: không thấy câu hỏi DNS kiểm bản mới nào - phép đo hỏng")
            return 1
        print("== Tắt kiểm bản mới")
        if mot_luot(cli, b.pid, tam / "tat", False):
            print("TRƯỢT: vẫn có gói ra ngoài khi đã tắt kiểm bản mới")
            return 1
    finally:
        b.kill()
        b.wait()
        shutil.rmtree(tam, ignore_errors=True)
    print("Chế độ máy bay + đường mạng ra ngoài (CLI): ĐẠT")
    return 0


def main() -> int:
    if len(sys.argv) == 3 and sys.argv[1] == "--ben-trong":
        return ben_trong(Path(sys.argv[2]))
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    cli = Path(sys.argv[1]).resolve(strict=True)
    co = ["-nm"] if os.geteuid() == 0 else ["-Urnm"]
    return subprocess.run(["unshare", *co, sys.executable, "-I", str(Path(__file__).resolve()), "--ben-trong", str(cli)]).returncode


if __name__ == "__main__":
    sys.exit(main())
