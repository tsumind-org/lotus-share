#!/usr/bin/env python3
"""Thử chế độ máy bay + đo đường mạng ra ngoài của CLI (NB1R, PRODUCT_POLICY.md mục 7, ADR-0008).

Dựng hai máy ảo mạng (network namespace) nối nhau bằng một dây mạng, KHÔNG có Internet. Gói gửi ra ngoài mạng nội bộ đi tới một
cổng mạng giả nên vẫn thấy được trên dây nhưng không tới đâu. Trên đó chạy lotus-share-cli thật, gửi tệp và văn bản rồi đối chiếu:

  1. Mất Internet vẫn gửi/nhận đủ, đúng SHA-256 (tìm máy theo tên và theo địa chỉ IP).
  2. Bật kiểm bản mới: gói ra ngoài chỉ là câu hỏi DNS cho máy chủ khai ở `update_hosts` của network-egress.json.
  3. Tắt kiểm bản mới (LOTUS_SHARE_KHONG_KIEM_CAP_NHAT): không gói nào ra ngoài.

Lượt 2 phải THẤY câu hỏi DNS; không thấy nghĩa là phép đo hỏng và lượt 3 vô nghĩa. Rơi dù một gói cũng TRƯỢT.

Giới hạn: chỉ đo CLI (tìm máy, gửi/nhận, kiểm bản mới) khi KHÔNG có Internet, nên không thấy CLI sẽ nối đi đâu sau khi DNS trả lời
và không đo phần tải gói cập nhật. Không thấy yêu cầu nhờ tiến trình khác qua ổ cắm Unix (vd. D-Bus).

Chỉ chạy trên Linux. Không cần root nếu hệ thống cho user namespace; runner GitHub thì chạy bằng sudo.

    python3 -I tools/do_mang_ngoai.py target/debug/lotus-share-cli
"""

from __future__ import annotations

import ctypes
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
IP_A, IP_B = "10.77.0.1", "10.77.0.2"
DNS_GIA = "192.0.2.53"
MAC_A, MAC_B = "02:00:00:00:00:0a", "02:00:00:00:00:0b"
MAC_GIA = "02:00:00:00:00:fe"  # cổng mạng giả: mọi gói có định tuyến ra ngoài đều mang MAC đích này
# Địa chỉ của chính cổng mạng nằm trong mạng nội bộ: CLI quét cả dải /24 khi tìm máy nên có gõ cửa địa chỉ này.
CONG_V4, CONG_V6 = "10.77.0.254", "fd77::fe"
SO_ATTACH_FILTER = 26
SOL_PACKET, PACKET_STATISTICS = 263, 6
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
    """Mô tả đích nếu khung Ethernet rời mạng nội bộ; None nếu ở trong mạng. Khung không đọc được coi là ra ngoài."""
    ra_cong = khung[:6] == bytes.fromhex(MAC_GIA.replace(":", ""))
    try:
        loai = struct.unpack("!H", khung[12:14])[0]
        ip = khung[14:]
        if loai == 0x0800:
            dich: ipaddress.IPv4Address | ipaddress.IPv6Address = ipaddress.IPv4Address(ip[16:20])
            giao_thuc, than = ip[9], ip[(ip[0] & 0x0F) * 4 :]
            # Multicast chỉ ở phạm vi link-local (224.0.0.0/24, ff01/ff02) mới không rời mạng nội bộ qua bộ định tuyến.
            rong = dich.is_multicast and dich.packed[:3] != b"\xe0\x00\x00"
        elif loai == 0x86DD:
            dich = ipaddress.IPv6Address(ip[24:40])
            giao_thuc, than = ip[6], ip[40:]
            rong = dich.is_multicast and (dich.packed[1] & 0x0F) > 2
        else:
            return f"khung loại {loai:#06x}" if ra_cong else None
        if rong:
            return f"multicast {dich}"
        if not ra_cong or str(dich) in (CONG_V4, CONG_V6):
            return None
        cong = struct.unpack("!H", than[2:4])[0] if giao_thuc in (6, 17) else 0
        if str(dich) == DNS_GIA and cong == 53 and giao_thuc == 17:
            return "dns " + ten_dns(than[8:])
        return f"ip {dich} giao thức {giao_thuc} cổng {cong}"
    except (struct.error, IndexError, ValueError):
        return "khung không đọc được"


def gan_bo_loc(s: socket.socket) -> None:
    """Bỏ khung gửi thẳng cho máy A hoặc B ngay trong nhân: đó là lượng dữ liệu truyền tệp, giữ lại thì bộ đệm tràn và rơi gói."""
    lenh = (
        (0x20, 0, 0, 0),  # A = 4 byte đầu MAC đích
        (0x15, 0, 3, 0x02000000),  # khác tiền tố => giữ
        (0x28, 0, 0, 4),  # A = 2 byte cuối MAC đích
        (0x15, 2, 0, int(MAC_A[-5:].replace(":", ""), 16)),  # máy A => bỏ
        (0x15, 1, 0, int(MAC_B[-5:].replace(":", ""), 16)),  # máy B => bỏ
        (0x06, 0, 0, 0x40000),
        (0x06, 0, 0, 0),
    )
    ma = ctypes.create_string_buffer(b"".join(struct.pack("HBBI", *x) for x in lenh))
    s.setsockopt(socket.SOL_SOCKET, SO_ATTACH_FILTER, struct.pack("HL", len(lenh), ctypes.addressof(ma)))


class BatGoi:
    """Ghi mọi khung trên dây nối hai máy, trừ khung gửi thẳng cho máy A hoặc B."""

    def __init__(self, card: str) -> None:
        # Giao thức 0: chưa nhận gì cho tới khi gắn xong bộ lọc và chọn card.
        self.s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, 0)
        gan_bo_loc(self.s)
        self.s.bind((card, 0x0003))
        self.s.settimeout(0.3)
        self.ngoai: list[str] = []
        self.tong = 0
        self.dung = threading.Event()
        self.luong = threading.Thread(target=self._doc, daemon=True)
        self.luong.start()

    def _doc(self) -> None:
        while True:
            try:
                khung = self.s.recv(65535)
            except TimeoutError:
                if self.dung.is_set():  # chỉ dừng khi hàng đợi đã cạn
                    return
                continue
            self.tong += 1
            mo_ta = dich_ra_ngoai(khung)
            if mo_ta:
                self.ngoai.append(mo_ta)

    def ket_thuc(self) -> list[str]:
        """Dừng đo, trả danh sách đích ra ngoài; phép đo không trọn vẹn thì TRƯỢT."""
        song = self.luong.is_alive()
        self.dung.set()
        self.luong.join(30)
        _, roi = struct.unpack("II", self.s.getsockopt(SOL_PACKET, PACKET_STATISTICS, 8))
        if not song or self.luong.is_alive() or roi:
            raise SystemExit(f"TRƯỢT: phép đo không trọn vẹn (rơi {roi} gói, luồng đọc còn chạy: {song})")
        self.s.close()
        return self.ngoai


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


def dung_mang(tam: Path, b: subprocess.Popen[bytes]) -> None:
    """Nối máy A (tiến trình này) với máy B (namespace mạng của tiến trình b)."""
    chay("mount", "--make-rprivate", "/")
    # Không để phân giải tên đi vòng qua systemd-resolved của máy thật (ổ cắm Unix không bị namespace mạng chặn).
    for dich, noi_dung in (
        ("/etc/resolv.conf", f"nameserver {DNS_GIA}\nsearch .\noptions timeout:1 attempts:1\n"),
        ("/etc/nsswitch.conf", "hosts: files dns\n"),
    ):
        tep = tam / Path(dich).name
        tep.write_text(noi_dung)
        chay("mount", "--bind", str(tep), os.path.realpath(dich))
    goc = os.readlink("/proc/self/ns/net")
    for _ in range(100):
        if os.readlink(f"/proc/{b.pid}/ns/net") != goc:
            break
        time.sleep(0.05)
    else:
        raise SystemExit("Không tạo được network namespace cho máy B")
    chay("ip", "link", "add", "vA", "address", MAC_A, "type", "veth", "peer", "name", "vB", "address", MAC_B, "netns", str(b.pid))
    vao_b = ["nsenter", "-t", str(b.pid), "-n"]
    for vao, card, so in (([], "vA", 1), (vao_b, "vB", 2)):
        for lenh in (
            "link set lo up",
            f"addr add 10.77.0.{so}/24 dev {card}",
            f"addr add fd77::{so}/64 dev {card} nodad",
            f"link set {card} up",
            f"neigh add {CONG_V4} lladdr {MAC_GIA} dev {card}",
            f"route add default via {CONG_V4} dev {card}",
            f"-6 neigh add {CONG_V6} lladdr {MAC_GIA} dev {card}",
            f"-6 route add default via {CONG_V6} dev {card}",
        ):
            chay(*vao, "ip", *lenh.split())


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
    ngoai = goi.ket_thuc()
    if goi.tong == 0:
        raise SystemExit("TRƯỢT: không ghi được gói multicast/ARP nào - phép đo hỏng")
    print(f"  Đã ghi {goi.tong} gói ngoài phần truyền thẳng giữa hai máy, không rơi gói nào; {len(ngoai)} gói ra ngoài: {sorted(set(ngoai))}")
    return ngoai


def tu_kiem_bo_do(pid_b: int) -> None:
    """Gửi thử gói thẳng ra ngoài (không qua DNS) từ cả hai máy: bộ đo phải bắt được hết."""
    gui = "import socket,sys\nfor d in sys.argv[1:]:\n s=socket.socket(socket.AF_INET6 if ':' in d else socket.AF_INET,socket.SOCK_DGRAM)\n s.sendto(b'thu',(d,9))"
    goi = BatGoi("vA")
    can: list[str] = []
    for vao, dich in (([], ["198.51.100.9", "2001:db8::9", "169.254.169.254"]), (["nsenter", "-t", str(pid_b), "-n"], ["198.51.100.8", "2001:db8::8"])):
        chay(*vao, sys.executable, "-I", "-c", gui, *dich)
        can += dich
    time.sleep(1)
    ngoai = goi.ket_thuc()
    thieu = [d for d in can if f"ip {d} giao thức 17 cổng 9" not in ngoai]
    if thieu:
        raise SystemExit(f"TRƯỢT: bộ đo không bắt được gói tới {thieu}; chỉ thấy {ngoai}")
    print("== Bộ đo bắt được mọi gói thử gửi thẳng ra ngoài từ cả hai máy (IPv4, IPv6)")


def ben_trong(cli: Path) -> int:
    cho_phep = {"dns " + h for h in json.loads((GOC / "network-egress.json").read_text())["update_hosts"]}
    tam = Path(tempfile.mkdtemp(prefix="lotus-do-mang-"))
    b = subprocess.Popen(["unshare", "-n", "sleep", "600"])
    try:
        dung_mang(tam, b)
        tu_kiem_bo_do(b.pid)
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
