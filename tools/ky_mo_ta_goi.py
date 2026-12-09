#!/usr/bin/env python3
"""Ký mô tả gói cập nhật một chạm (ADR-0004 mục 2.3; APP_INTEGRITY.md 2.7.1).

Chạy trong job `ky-mo-ta-goi` của `.github/workflows/release-lotus.yml` (Environment `release`). Với mỗi đích ở
`data/updater/dich.json` có tệp gói trong thư mục `--dist`, ghi cạnh đó:

- `lotus-share_<V>_update-<platform>-<arch>.json` = `{"v":1,"product","platform","arch","version","asset","size","sha256"}`
- `<tên trên>.sig` = JWS payload tách `<b64url(header)>..<b64url(chữ ký)>`, header `{"alg":"EdDSA","kid":<kid>}`.

Khoá riêng Ed25519 (PEM PKCS#8) đọc từ biến môi trường `LOTUS_UPDATER_KEY`, chỉ đưa cho `openssl` qua stdin - không ghi
đĩa, không in. Trước khi ký: khoá công khai suy ra từ khoá riêng phải trùng `x` của `kid` trong `--jwks` (secret bị tráo
⇒ dừng). Sau khi ký: kiểm lại từng chữ ký bằng khoá công khai trong `--jwks` (không dùng khoá riêng).
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

PRODUCT = "lotus-share"
VERSION_RE = re.compile(r"^[0-9]{2}\.[0-9]{1,2}\.[0-9]{4}$")
MAX_PACKAGE_BYTES = 512 * 1024 * 1024
MAX_DESCRIPTOR_BYTES = 4 * 1024
MAX_SIGNATURE_BYTES = 1024
# Tiền tố DER SubjectPublicKeyInfo của Ed25519 (RFC 8410) - nối 32 byte khoá công khai.
ED25519_SPKI_PREFIX = bytes.fromhex("302a300506032b6570032100")


class Loi(Exception):
    """Lỗi dừng ký (thông báo tiếng Việt, không chứa bí mật)."""


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def b64url_decode(s: str) -> bytes:
    return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))


def child_env() -> dict[str, str]:
    """Môi trường cho tiến trình con: bỏ khoá - openssl nhận khoá qua stdin, không cần biến."""
    return {k: v for k, v in os.environ.items() if k != "LOTUS_UPDATER_KEY"}


def openssl(args: list[str], stdin: bytes) -> bytes:
    r = subprocess.run(["openssl", *args], input=stdin, capture_output=True, check=False, env=child_env())
    if r.returncode != 0:
        # Chỉ báo mã thoát: stderr của openssl có thể nhắc tới đầu vào.
        raise Loi(f"openssl {args[0]} thất bại (mã {r.returncode})")
    return r.stdout


def public_from_private(key_pem: bytes) -> bytes:
    der = openssl(["pkey", "-in", "/dev/stdin", "-pubout", "-outform", "DER"], key_pem)
    if len(der) != 44 or not der.startswith(ED25519_SPKI_PREFIX):
        raise Loi("khoá trong LOTUS_UPDATER_KEY không phải Ed25519")
    return der[-32:]


def sign(key_pem: bytes, message: bytes, tmp: Path) -> bytes:
    msg = tmp / "vao.bin"
    msg.write_bytes(message)
    sig = openssl(["pkeyutl", "-sign", "-rawin", "-inkey", "/dev/stdin", "-in", str(msg)], key_pem)
    if len(sig) != 64:
        raise Loi("chữ ký Ed25519 không đủ 64 byte")
    return sig


def verify(public: bytes, message: bytes, sig: bytes, tmp: Path) -> bool:
    pub = tmp / "khoa-cong-khai.der"
    pub.write_bytes(ED25519_SPKI_PREFIX + public)
    msg = tmp / "vao.bin"
    msg.write_bytes(message)
    s = tmp / "chu-ky.bin"
    s.write_bytes(sig)
    r = subprocess.run(
        ["openssl", "pkeyutl", "-verify", "-rawin", "-pubin", "-keyform", "DER", "-inkey", str(pub),
         "-in", str(msg), "-sigfile", str(s)],
        capture_output=True, check=False, env=child_env(),
    )
    return r.returncode == 0


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_targets(path: Path) -> list[dict[str, object]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    targets = data["dich"]
    if not isinstance(targets, list) or not targets:
        raise Loi(f"{path}: danh sách đích rỗng")
    return targets


def load_public(jwks: Path, kid: str) -> bytes:
    data = json.loads(jwks.read_text(encoding="utf-8"))
    for k in data["keys"]:
        if k.get("kid") == kid:
            if (k.get("kty"), k.get("crv"), k.get("alg")) != ("OKP", "Ed25519", "EdDSA"):
                raise Loi(f"{jwks}: khoá {kid} không phải Ed25519/EdDSA")
            x = b64url_decode(str(k["x"]))
            if len(x) != 32:
                raise Loi(f"{jwks}: khoá {kid} không đủ 32 byte")
            return x
    raise Loi(f"{jwks}: không có khoá {kid}")


def run(dist: Path, version: str, targets_path: Path, jwks: Path, kid: str, key_pem: bytes) -> list[str]:
    if not VERSION_RE.fullmatch(version):
        raise Loi(f"phiên bản '{version}' sai khuôn YY.M.DDNN")
    public = load_public(jwks, kid)
    if public_from_private(key_pem) != public:
        raise Loi(f"khoá riêng trong LOTUS_UPDATER_KEY không khớp khoá công khai {kid} trong {jwks}")
    header = b64url(json.dumps({"alg": "EdDSA", "kid": kid}, separators=(",", ":")).encode())
    written: list[str] = []
    missing: list[str] = []
    with tempfile.TemporaryDirectory(prefix="ky-mo-ta-") as t:
        tmp = Path(t)
        for d in load_targets(targets_path):
            platform, arch = str(d["platform"]), str(d["arch"])
            asset = str(d["asset"]).replace("{v}", version)
            pkg = dist / asset
            if not pkg.is_file():
                if d.get("bat_buoc") is True:
                    missing.append(asset)
                continue
            size = pkg.stat().st_size
            if size == 0 or size > MAX_PACKAGE_BYTES:
                raise Loi(f"{asset}: cỡ {size} byte ngoài khoảng cho phép")
            body = json.dumps(
                {"v": 1, "product": PRODUCT, "platform": platform, "arch": arch, "version": version,
                 "asset": asset, "size": size, "sha256": sha256_file(pkg)},
                separators=(",", ":"),
            ).encode()
            message = f"{header}.{b64url(body)}".encode("ascii")
            sig = sign(key_pem, message, tmp)
            if not verify(public, message, sig, tmp):
                raise Loi(f"{asset}: chữ ký vừa tạo không kiểm được bằng khoá công khai")
            jws = f"{header}..{b64url(sig)}".encode("ascii")
            if len(body) > MAX_DESCRIPTOR_BYTES or len(jws) > MAX_SIGNATURE_BYTES:
                raise Loi(f"{asset}: mô tả/chữ ký vượt trần của app")
            name = f"{PRODUCT}_{version}_update-{platform}-{arch}.json"
            (dist / name).write_bytes(body)
            (dist / f"{name}.sig").write_bytes(jws)
            written.append(name)
    if missing:
        raise Loi("thiếu gói bắt buộc: " + ", ".join(missing))
    return written


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--dist", type=Path, required=True)
    p.add_argument("--version", required=True)
    p.add_argument("--dich", type=Path, default=Path("data/updater/dich.json"))
    p.add_argument("--jwks", type=Path, default=Path("data/updater/jwks.json"))
    p.add_argument("--kid", default="lotus-share-updater-2026")
    a = p.parse_args()
    key = os.environ.get("LOTUS_UPDATER_KEY", "")
    if not key.strip():
        print("::error::Thiếu LOTUS_UPDATER_KEY (job phải chạy trong Environment release)", file=sys.stderr)
        return 1
    try:
        names = run(a.dist, a.version, a.dich, a.jwks, a.kid, key.encode())
    except Loi as e:
        print(f"::error::{e}", file=sys.stderr)
        return 1
    for n in names:
        print(f"Đã ký {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
