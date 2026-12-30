#!/usr/bin/env python3
"""Kiểm và ký APK tách khỏi bước dựng (phiếu HD-0278 mục 2.2).

Job `android` của `.github/workflows/release-lotus.yml` dựng APK CHƯA ký, không thấy khoá nào. Job `ky-goi` (Environment
`release`) chạy công cụ này để ký; job đó không cài phụ thuộc của dự án.

- `kiem --vao <thư mục>`: đủ bốn APK chưa ký, đúng tên gói, tên phiên bản, `versionCode = số build * 10 + mã ABI`, căn lề
  16 KiB. Không cần khoá.
- `ky --vao <thư mục> --ra <thư mục>`: kiểm như trên, ký bằng `apksigner`, rồi kiểm lại từng APK đã ký: lược đồ v2, đúng
  MỘT chứng thư và trùng vân tay ghim `--chung-thu`. Sai bất kỳ điều gì thì xoá tệp đã ký và dừng.
- `kiem-ky --vao <thư mục>`: APK trong thư mục (được có tệp khác) là đúng bốn gói đã ký ở trên. Không cần khoá. Chạy sau mỗi
  lần gộp artifact của job khác vào cùng thư mục, trước khi ký mô tả gói hay phát hành.

Khoá đọc từ biến môi trường: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`. Kho khoá chỉ nằm trong thư mục tạm quyền
0700 lúc ký; mật khẩu tới `apksigner` qua biến môi trường, không qua argv, không in. Chỉ lệnh ký thấy mật khẩu.

`apksigner` là mã chạm vào khoá nên ghim cả phiên bản lẫn SHA-256 (`APKSIGNER_JAR_SHA256`); ảnh máy chạy đổi thì dừng.
"""

from __future__ import annotations

import argparse
import base64
import binascii
import hashlib
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

PRODUCT = "lotus-share"
PACKAGE = "com.tsumind.lotusshare"
BUILD_TOOLS = "37.0.0"
APKSIGNER_JAR_SHA256 = "2defad215d7ff52968a409cde528cdaef7918b115e276b8e3378ca7a178e4180"
# Alias nằm TRONG keystore thật (tạo 26/12/2026, ADR-0008) - giữ nguyên, đổi là hỏng ký APK.
KEY_ALIAS = "lotus-share"
# Hậu tố tên tệp => mã ABI trong versionCode (app/android/app/build.gradle).
ABI = {"universal": 0, "x64": 1, "armv7": 2, "arm64": 3}
SECRET_ENV = ("ANDROID_KEYSTORE_BASE64", "ANDROID_KEYSTORE_PASSWORD")
VERSION_LINE_RE = re.compile(r"^version: ([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$", re.MULTILINE)
PACKAGE_RE = re.compile(r"^package: name='([^']*)' versionCode='([0-9]*)' versionName='([^']*)'", re.MULTILINE)
# apksigner in nhiều dạng: "Signer #1 certificate ...", "V2 Signer: certificate ...", "Signer (minSdkVersion=..) certificate ...".
DIGEST_RE = re.compile(r"^.*Signer.*certificate SHA-256 digest: ([0-9a-f]{64})\s*$", re.MULTILINE)
SCHEME_RE = re.compile(r"^Verified using (v[0-9.]+) scheme .*: true\s*$", re.MULTILINE)


class Loi(Exception):
    """Lỗi dừng (thông báo tiếng Việt, không chứa bí mật)."""


def child_env() -> dict[str, str]:
    """Môi trường cho tiến trình con không cần khoá."""
    return {k: v for k, v in os.environ.items() if k not in SECRET_ENV}


def unsigned_name(version: str, suffix: str) -> str:
    return f"{PRODUCT}_{version}_android-{suffix}_chua-ky.apk"


def signed_name(version: str, suffix: str) -> str:
    return f"{PRODUCT}_{version}_android-{suffix}.apk"


def tool_dir() -> Path:
    home = os.environ.get("ANDROID_HOME", "")
    d = Path(home) / "build-tools" / BUILD_TOOLS
    jar = d / "lib" / "apksigner.jar"
    if not home or not jar.is_file():
        raise Loi(f"không có Android build-tools {BUILD_TOOLS} trong ANDROID_HOME")
    if hashlib.sha256(jar.read_bytes()).hexdigest() != APKSIGNER_JAR_SHA256:
        raise Loi(f"apksigner.jar {BUILD_TOOLS} không khớp mã băm đã ghim")
    return d


def java() -> str:
    """Chạy thẳng tệp jar đã kiểm mã băm, không qua script bao ngoài."""
    for var in ("JAVA_HOME_21_X64", "JAVA_HOME"):
        home = os.environ.get(var, "")
        if home and (Path(home) / "bin" / "java").is_file():
            return str(Path(home) / "bin" / "java")
    raise Loi("không thấy Java (JAVA_HOME_21_X64 hoặc JAVA_HOME)")


def read_version(pubspec: Path) -> tuple[str, int]:
    m = VERSION_LINE_RE.search(pubspec.read_text(encoding="utf-8"))
    if m is None:
        raise Loi(f"{pubspec}: không đọc được dòng version")
    return m.group(1), int(m.group(2))


def run_text(args: list[str]) -> tuple[int, str]:
    r = subprocess.run(args, capture_output=True, text=True, check=False, env=child_env())
    return r.returncode, r.stdout + r.stderr


def check_aligned(tools: Path, apk: Path) -> None:
    code, _ = run_text([str(tools / "zipalign"), "-c", "-P", "16", "4", str(apk)])
    if code != 0:
        raise Loi(f"{apk.name}: chưa căn lề 16 KiB")


def check_badging(tools: Path, apk: Path, version: str, build: int, suffix: str) -> None:
    code, out = run_text([str(tools / "aapt2"), "dump", "badging", str(apk)])
    m = PACKAGE_RE.search(out)
    if code != 0 or m is None:
        raise Loi(f"{apk.name}: aapt2 không đọc được")
    want = (PACKAGE, str(build * 10 + ABI[suffix]), version)
    if m.groups() != want:
        raise Loi(f"{apk.name}: (tên gói, versionCode, phiên bản) = {m.groups()}, cần {want}")


def signer_state(tools: Path, apk: Path) -> tuple[bool, str]:
    code, out = run_text([java(), "-jar", str(tools / "lib" / "apksigner.jar"), "verify", "--verbose", "--print-certs", str(apk)])
    return code == 0, out


def check_input(tools: Path, src: Path, version: str, build: int) -> None:
    want = {unsigned_name(version, s) for s in ABI}
    got = {p.name for p in src.iterdir()}
    if got != want:
        raise Loi(f"{src}: thiếu {sorted(want - got)}, thừa {sorted(got - want)}")
    for suffix in ABI:
        apk = src / unsigned_name(version, suffix)
        check_badging(tools, apk, version, build, suffix)
        check_aligned(tools, apk)
        ok, _ = signer_state(tools, apk)
        if ok:
            raise Loi(f"{apk.name}: đã có chữ ký - job dựng không được ký")


def check_signed(tools: Path, apk: Path, want_cert: str) -> None:
    ok, out = signer_state(tools, apk)
    if not ok or SCHEME_RE.findall(out) != ["v2"]:
        raise Loi(f"{apk.name}: chữ ký không hợp lệ hoặc không phải chỉ lược đồ v2")
    digests = set(DIGEST_RE.findall(out))
    if digests != {want_cert}:
        raise Loi(f"{apk.name}: ký bằng chứng thư {sorted(digests)}, không phải {want_cert}")
    check_aligned(tools, apk)


def check_signed_set(tools: Path, src: Path, version: str, build: int, want_cert: str) -> None:
    want = {signed_name(version, s) for s in ABI}
    got = {p.name for p in src.iterdir() if p.name.lower().endswith(".apk")}
    if got != want:
        raise Loi(f"{src}: thiếu {sorted(want - got)}, thừa {sorted(got - want)}")
    for suffix in ABI:
        apk = src / signed_name(version, suffix)
        check_badging(tools, apk, version, build, suffix)
        check_signed(tools, apk, want_cert)


def sign_one(tools: Path, keystore: Path, password: str, src: Path, dst: Path) -> None:
    env = child_env()
    env["ANDROID_KEYSTORE_PASSWORD"] = password
    # Chỉ v2, như mọi APK đã phát hành.
    r = subprocess.run(
        [java(), "-jar", str(tools / "lib" / "apksigner.jar"), "sign", "--ks", str(keystore), "--ks-key-alias", KEY_ALIAS,
         "--ks-pass", "env:ANDROID_KEYSTORE_PASSWORD", "--v3-signing-enabled", "false",
         "--v4-signing-enabled", "false", "--out", str(dst), str(src)],
        capture_output=True, check=False, env=env,
    )
    if r.returncode != 0:
        # Chỉ báo mã thoát: thông báo của công cụ có thể nhắc tới đầu vào.
        raise Loi(f"{src.name}: apksigner ký thất bại (mã {r.returncode})")


def sign_all(tools: Path, src: Path, out: Path, version: str, want_cert: str, keystore_b64: str, password: str) -> list[Path]:
    try:
        keystore_bytes = base64.b64decode(keystore_b64, validate=True)
    except binascii.Error:
        raise Loi("ANDROID_KEYSTORE_BASE64 không phải base64") from None
    out.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    try:
        with tempfile.TemporaryDirectory(prefix="ky-apk-") as t:  # quyền 0700, xoá cả khi lỗi
            keystore = Path(t) / "kho-khoa"
            keystore.touch(mode=0o600)
            keystore.write_bytes(keystore_bytes)
            for suffix in ABI:
                dst = out / signed_name(version, suffix)
                written.append(dst)
                sign_one(tools, keystore, password, src / unsigned_name(version, suffix), dst)
        for dst in written:
            check_signed(tools, dst, want_cert)
    except Loi:
        for dst in written:
            dst.unlink(missing_ok=True)
        raise
    return written


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("viec", choices=("kiem", "ky", "kiem-ky"))
    p.add_argument("--vao", type=Path, required=True)
    p.add_argument("--ra", type=Path)
    p.add_argument("--pubspec", type=Path, default=Path("app/pubspec.yaml"))
    p.add_argument("--chung-thu", default=os.environ.get("ANDROID_CERT_SHA256", ""))
    a = p.parse_args()
    try:
        version, build = read_version(a.pubspec)
        tools = tool_dir()
        if a.viec == "kiem":
            check_input(tools, a.vao, version, build)
            print(f"Đủ {len(ABI)} APK chưa ký, đúng tên gói, versionCode và căn lề")
            return 0
        if not re.fullmatch(r"[0-9a-f]{64}", a.chung_thu):
            raise Loi("thiếu vân tay chứng thư ghim (--chung-thu hoặc ANDROID_CERT_SHA256)")
        if a.viec == "kiem-ky":
            check_signed_set(tools, a.vao, version, build, a.chung_thu)
            print(f"Đủ {len(ABI)} APK đã ký đúng chứng thư ghim")
            return 0
        if a.ra is None:
            raise Loi("thiếu --ra")
        keystore_b64, password = (os.environ.get(k, "") for k in SECRET_ENV)
        if not keystore_b64 or not password:
            raise Loi("thiếu secret ANDROID_KEYSTORE_BASE64/ANDROID_KEYSTORE_PASSWORD ở Environment release"
                      " - chủ dự án chạy tools/day-khoa-ky-android.sh")
        check_input(tools, a.vao, version, build)
        for dst in sign_all(tools, a.vao, a.ra, version, a.chung_thu, keystore_b64, password):
            print(f"Đã ký {dst.name}")
    except Loi as e:
        print(f"::error::{e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
