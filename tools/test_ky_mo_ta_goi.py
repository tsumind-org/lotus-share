#!/usr/bin/env python3
"""Test `tools/ky_mo_ta_goi.py` bằng khoá Ed25519 tạm sinh trong tiến trình (không ghi đĩa, không in).

Chạy: `python3 -I tools/test_ky_mo_ta_goi.py` (cần `openssl` >= 3). Đặt `KY_MO_TA_GIU=<thư mục>` để giữ lại mô tả gói đã ký
(đối chiếu thủ công với lõi Rust `update::verify_descriptor_with`).
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ky_mo_ta_goi as k  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
V = "26.12.1001"
KID = "lotus-share-updater-2026"


# Khoá THỬ công khai: hạt giống 32 byte 0x07 - cùng khoá `sk(7)` của test Rust `update::tests`. PKCS#8 DER (openssl 3 tự nhận
# định dạng, như khi đọc PEM của secret thật).
SEED7_DER = bytes.fromhex("302e020100300506032b657004220420") + bytes([7] * 32)
MAU = ROOT / "packages/core/src/update/mau"
MAU_GOI = b"lotus-share mau thu\n"


def new_key() -> bytes:
    return subprocess.run(["openssl", "genpkey", "-algorithm", "ED25519"], capture_output=True, check=True).stdout


def required_assets() -> list[str]:
    return [str(d["asset"]).replace("{v}", V) for d in k.load_targets(ROOT / "data/updater/dich.json")
            if d.get("bat_buoc") is True]


class KyMoTaGoi(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp(prefix="test-ky-mo-ta-"))
        self.dist = self.tmp / "dist"
        self.dist.mkdir()
        for a in required_assets():
            (self.dist / a).write_bytes(os.urandom(1000) + a.encode())
        self.key = new_key()
        self.jwks = self.tmp / "jwks.json"
        x = k.b64url(k.public_from_private(self.key))
        self.jwks.write_text(json.dumps({"keys": [
            {"kty": "OKP", "crv": "Ed25519", "x": x, "use": "sig", "alg": "EdDSA", "kid": KID}]}))

    def tearDown(self) -> None:
        keep = os.environ.get("KY_MO_TA_GIU")
        if keep:
            shutil.copytree(self.tmp, keep, dirs_exist_ok=True)
        shutil.rmtree(self.tmp)

    def sign(self, version: str = V, jwks: Path | None = None) -> list[str]:
        return k.run(self.dist, version, ROOT / "data/updater/dich.json", jwks or self.jwks, KID, self.key)

    def test_ky_dung_dinh_dang(self) -> None:
        names = self.sign()
        self.assertEqual(len(names), len(required_assets()))
        public = k.load_public(self.jwks, KID)
        for n in names:
            body = (self.dist / n).read_bytes()
            d = json.loads(body)
            self.assertEqual(list(d), ["v", "product", "platform", "arch", "version", "asset", "size", "sha256"])
            self.assertEqual((d["v"], d["product"], d["version"]), (1, "lotus-share", V))
            self.assertEqual(n, f"lotus-share_{V}_update-{d['platform']}-{d['arch']}.json")
            pkg = self.dist / d["asset"]
            self.assertEqual(d["size"], pkg.stat().st_size)
            self.assertEqual(d["sha256"], k.sha256_file(pkg))
            h, empty, s = (self.dist / f"{n}.sig").read_text().split(".")
            self.assertEqual(empty, "")
            self.assertEqual(json.loads(k.b64url_decode(h)), {"alg": "EdDSA", "kid": KID})
            msg = f"{h}.{k.b64url(body)}".encode()
            self.assertTrue(k.verify(public, msg, k.b64url_decode(s), self.tmp))
            self.assertFalse(k.verify(public, msg + b"x", k.b64url_decode(s), self.tmp))

    def test_trung_mau_lot_rust(self) -> None:
        """Đầu ra tất định với khoá thử sk(7) phải trùng byte mẫu mà test Rust `mau_tu_cong_cu_ky` kiểm bằng lõi."""
        (self.dist / f"lotus-share_{V}_windows-x64-setup.exe").write_bytes(MAU_GOI)
        jwks = self.tmp / "jwks7.json"
        jwks.write_text(json.dumps({"keys": [{"kty": "OKP", "crv": "Ed25519", "alg": "EdDSA", "kid": "thu",
                                              "x": k.b64url(k.public_from_private(SEED7_DER))}]}))
        k.run(self.dist, V, ROOT / "data/updater/dich.json", jwks, "thu", SEED7_DER)
        name = f"lotus-share_{V}_update-windows-x64.json"
        # Chỉ đặt KY_MO_TA_GHI_MAU khi CHỦ Ý đổi định dạng (rồi test Rust phải còn xanh); CI không đặt - khi đặt, so mẫu luôn đạt.
        if os.environ.get("KY_MO_TA_GHI_MAU"):
            MAU.mkdir(exist_ok=True)
            for n in (name, f"{name}.sig"):
                shutil.copy(self.dist / n, MAU / n)
        for n in (name, f"{name}.sig"):
            self.assertEqual((self.dist / n).read_bytes(), (MAU / n).read_bytes(), n)

    def test_goi_tuy_chon_co_thi_ky(self) -> None:
        (self.dist / f"lotus-share_{V}_windows-arm64-setup.exe").write_bytes(b"arm")
        self.assertIn(f"lotus-share_{V}_update-windows-arm64.json", self.sign())

    def test_thieu_goi_bat_buoc(self) -> None:
        (self.dist / f"lotus-share-cli_{V}_linux-x64").unlink()
        with self.assertRaisesRegex(k.Loi, "thiếu gói bắt buộc"):
            self.sign()

    def test_khoa_khong_khop_jwks(self) -> None:
        with self.assertRaisesRegex(k.Loi, "không khớp"):
            self.sign(jwks=ROOT / "data/updater/jwks.json")

    def test_phien_ban_sai_khuon(self) -> None:
        for bad in ("26.12.1", "v26.12.1001", "26.12.1001-beta.1", "2６.12.1001"):
            with self.assertRaisesRegex(k.Loi, "sai khuôn"):
                self.sign(version=bad)

    def test_goi_rong(self) -> None:
        (self.dist / f"lotus-share_{V}_android-x64.apk").write_bytes(b"")
        with self.assertRaisesRegex(k.Loi, "ngoài khoảng"):
            self.sign()


if __name__ == "__main__":
    unittest.main()
