#!/usr/bin/env python3
"""Gom gói của các job dựng vào một thư mục, mỗi artifact chỉ được mang đúng tên tệp của nó.

Dùng ở `.github/workflows/release-lotus.yml` (job `ky-goi`, `publish`) thay cho `merge-multiple` của `download-artifact`: gộp thẳng
thì artifact giải nén sau đè tệp trùng tên của artifact trước, nên một job dựng bị chiếm có thể thay bộ cài của nền tảng khác.

`--vao <thư mục>`: mỗi thư mục con là một artifact (đúng tên artifact). `--ra <thư mục>`: nơi nhận tệp, được có sẵn tệp khác.

- Artifact lạ, tệp lạ, thư mục con, liên kết tượng trưng, tệp trùng tên ở nơi nhận: dừng, không chuyển gì.
- Artifact thiếu tệp: dừng. Artifact vắng hẳn thì chỉ báo, trừ khi nằm trong `--bat-buoc` (job ARM64 được phép hỏng).
- Có mô tả gói đã ký (`*_update-*.json`) thì cỡ và SHA-256 của gói tương ứng phải trùng: gói không đổi từ lúc ký.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

PRODUCT = "lotus-share"
VERSION_RE = re.compile(r"[0-9]{2}\.[0-9]{1,2}\.[0-9]{4}")
# Khoá = tên artifact, giá trị = tên tệp được phép ({v} = phiên bản). Đổi tên gói ở job dựng thì đổi ở đây.
GOI: dict[str, tuple[str, ...]] = {
    "windows": ("lotus-share_{v}_windows-x64.zip", "lotus-share_{v}_windows-x64-setup.exe"),
    "windows-arm64": ("lotus-share_{v}_windows-arm64.zip", "lotus-share_{v}_windows-arm64-setup.exe"),
    "linux": ("lotus-share_{v}_linux-x64.tar.gz", "lotus-share-{v}-linux-x86-64.AppImage", "lotus-share-{v}-linux-x86-64.AppImage.zsync"),
    "linux-arm64": (
        "lotus-share_{v}_linux-arm64.tar.gz", "lotus-share-{v}-linux-arm-64.AppImage", "lotus-share-{v}-linux-arm-64.AppImage.zsync"),
    "cli-ubuntu-22.04": ("lotus-share-cli_{v}_linux-x64",),
    "cli-ubuntu-22.04-arm": ("lotus-share-cli_{v}_linux-arm64",),
    "cli-windows-2025": ("lotus-share-cli_{v}_windows-x64.exe",),
    "cli-windows-11-arm": ("lotus-share-cli_{v}_windows-arm64.exe",),
    "android": tuple(f"lotus-share_{{v}}_android-{s}.apk" for s in ("universal", "arm64", "armv7", "x64")),
}
MO_TA = "mo-ta-goi"
# Không bao giờ gom: APK chưa ký chỉ dành cho job ký.
BO_QUA = "android-chua-ky"


class Loi(Exception):
    """Lỗi dừng (thông báo tiếng Việt)."""


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def check_names(artifact: Path, version: str) -> None:
    got = set()
    for p in artifact.iterdir():
        if p.is_symlink() or not p.is_file():
            raise Loi(f"artifact {artifact.name}: {p.name} không phải tệp thường")
        got.add(p.name)
    if artifact.name == MO_TA:
        pattern = re.compile(rf"{PRODUCT}_{re.escape(version)}_update-(?:cli-)?[a-z0-9]+-[a-z0-9]+\.json")
        descriptors = {n for n in got if pattern.fullmatch(n)}
        want = descriptors | {f"{n}.sig" for n in descriptors}
        if not descriptors:
            raise Loi(f"artifact {MO_TA}: không có mô tả gói nào")
    else:
        want = {n.replace("{v}", version) for n in GOI[artifact.name]}
    if got != want:
        raise Loi(f"artifact {artifact.name}: thiếu {sorted(want - got)}, thừa {sorted(got - want)}")


def check_descriptors(out: Path, version: str) -> int:
    paths = sorted(out.glob(f"{PRODUCT}_{version}_update-*.json"))
    for p in paths:
        d = json.loads(p.read_text(encoding="utf-8"))
        name = str(d["asset"])
        pkg = out / name
        if Path(name).name != name or not pkg.is_file():
            raise Loi(f"{p.name}: không có gói {name}")
        if pkg.stat().st_size != d["size"] or sha256_file(pkg) != d["sha256"]:
            raise Loi(f"{name}: khác gói lúc ký mô tả")
    return len(paths)


def run(src: Path, out: Path, version: str, required: list[str]) -> list[str]:
    if not VERSION_RE.fullmatch(version):
        raise Loi(f"phiên bản '{version}' sai khuôn YY.M.DDNN")
    artifacts = sorted(p for p in src.iterdir() if p.name != BO_QUA)
    strange = [p.name for p in artifacts if p.is_symlink() or not p.is_dir() or (p.name != MO_TA and p.name not in GOI)]
    if strange:
        raise Loi(f"artifact lạ: {strange}")
    missing = sorted(set(required) - {p.name for p in artifacts})
    if missing:
        raise Loi(f"thiếu artifact bắt buộc: {missing}")
    files: list[Path] = []
    for a in artifacts:
        check_names(a, version)
        files += sorted(a.iterdir())
    out.mkdir(parents=True, exist_ok=True)
    clash = [f.name for f in files if (out / f.name).exists()]
    if clash:
        raise Loi(f"đã có sẵn ở {out}: {clash}")
    for f in files:
        shutil.move(str(f), str(out / f.name))
    for name in sorted(set(GOI) - {p.name for p in artifacts}):
        print(f"Không có artifact {name}")
    print(f"Mô tả gói đã ký khớp: {check_descriptors(out, version)}")
    return [f.name for f in files]


def main() -> int:
    p = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    p.add_argument("--vao", type=Path, required=True)
    p.add_argument("--ra", type=Path, required=True)
    p.add_argument("--version", required=True)
    p.add_argument("--bat-buoc", nargs="*", default=[])
    a = p.parse_args()
    try:
        for name in run(a.vao, a.ra, a.version, a.bat_buoc):
            print(f"Đã gom {name}")
    except Loi as e:
        print(f"::error::{e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
