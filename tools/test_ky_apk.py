#!/usr/bin/env python3
"""Test `tools/ky_apk.py` bằng bốn APK rỗng tự sinh và một khoá thử tạo tại chỗ, xoá ngay khi xong. Không dùng khoá thật.

Chạy: `ANDROID_HOME=<sdk> JAVA_HOME=<jdk> python3 -I tools/test_ky_apk.py` (cần build-tools ghim trong ky_apk.py, một platform).
"""

from __future__ import annotations

import base64
import hashlib
import os
import secrets
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ky_apk as k  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
V = "26.12.3001"
BUILD = 26123001
MANIFEST = """<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="{pkg}">
<uses-sdk android:minSdkVersion="24" android:targetSdkVersion="37"/><application android:hasCode="false"/></manifest>"""


def call(args: list[str]) -> None:
    subprocess.run(args, capture_output=True, check=True)


class KyApk(unittest.TestCase):
    base: Path
    tools: Path
    password: str
    keystore_b64: str
    cert: str

    @classmethod
    def setUpClass(cls) -> None:
        cls.base = Path(tempfile.mkdtemp(prefix="test-ky-apk-"))
        cls.tools = k.tool_dir()
        (cls.base / "goc").mkdir()
        for suffix, abi in k.ABI.items():
            cls.make_apk(cls.base / "goc" / k.unsigned_name(V, suffix), k.PACKAGE, BUILD * 10 + abi)
        cls.password = secrets.token_hex(16)
        cls.keystore_b64, cls.cert = cls.make_key(k.KEY_ALIAS)

    @classmethod
    def tearDownClass(cls) -> None:
        shutil.rmtree(cls.base)

    @classmethod
    def make_key(cls, alias: str) -> tuple[str, str]:
        """Khoá thử tự ký: (kho khoá dạng base64, SHA-256 chứng thư)."""
        store = cls.base / f"khoa-thu-{alias}.p12"
        keytool = str(Path(k.java()).with_name("keytool"))
        common = ["-keystore", str(store), "-storetype", "PKCS12", "-storepass:env", "MAT_KHAU_THU", "-alias", alias]
        env = {**os.environ, "MAT_KHAU_THU": cls.password}
        subprocess.run([keytool, "-genkeypair", "-keyalg", "RSA", "-keysize", "2048", "-validity", "2",
                        "-dname", "CN=khoa-thu", *common], capture_output=True, check=True, env=env)
        cert = subprocess.run([keytool, "-exportcert", *common], capture_output=True, check=True, env=env).stdout
        return base64.b64encode(store.read_bytes()).decode(), hashlib.sha256(cert).hexdigest()

    @classmethod
    def make_apk(cls, dst: Path, pkg: str, code: int) -> None:
        jars = sorted((Path(os.environ["ANDROID_HOME"]) / "platforms").glob("android-*/android.jar"))
        manifest = cls.base / "AndroidManifest.xml"
        manifest.write_text(MANIFEST.format(pkg=pkg), encoding="utf-8")
        raw = cls.base / "tho.apk"
        call([str(cls.tools / "aapt2"), "link", "-I", str(jars[-1]), "--manifest", str(manifest),
              "--version-code", str(code), "--version-name", V, "-o", str(raw)])
        call([str(cls.tools / "zipalign"), "-f", "-P", "16", "4", str(raw), str(dst)])

    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp(dir=self.base))
        self.src = self.tmp / "vao"
        shutil.copytree(self.base / "goc", self.src)

    def check(self) -> None:
        k.check_input(self.tools, self.src, V, BUILD)

    def test_du_bon_goi_chua_ky(self) -> None:
        self.check()

    def test_thieu_hoac_thua_goi(self) -> None:
        (self.src / "la.apk").write_bytes(b"x")
        with self.assertRaisesRegex(k.Loi, "la.apk"):
            self.check()
        (self.src / "la.apk").unlink()
        (self.src / k.unsigned_name(V, "arm64")).unlink()
        with self.assertRaisesRegex(k.Loi, "arm64"):
            self.check()

    def test_sai_ten_goi_hoac_version_code(self) -> None:
        apk = self.src / k.unsigned_name(V, "arm64")
        for pkg, code in (("com.la.khac", BUILD * 10 + 3), (k.PACKAGE, BUILD * 10 + 2)):
            self.make_apk(apk, pkg, code)
            with self.assertRaisesRegex(k.Loi, "versionCode"):
                self.check()

    def test_goi_chua_ky_khong_qua_kiem_dau_ra(self) -> None:
        with self.assertRaisesRegex(k.Loi, "chữ ký không hợp lệ"):
            k.check_signed(self.tools, self.src / k.unsigned_name(V, "x64"), "0" * 64)

    def test_khoa_khong_phai_base64(self) -> None:
        with self.assertRaisesRegex(k.Loi, "base64"):
            k.sign_all(self.tools, self.src, self.tmp / "ra", V, "0" * 64, "???", "")

    def sign(self, cert: str, keystore_b64: str, password: str) -> list[Path]:
        return k.sign_all(self.tools, self.src, self.tmp / "ra", V, cert, keystore_b64, password)

    def assert_no_output(self) -> None:
        self.assertEqual(list((self.tmp / "ra").iterdir()), [])

    def test_ky_dung_khoa(self) -> None:
        got = self.sign(self.cert, self.keystore_b64, self.password)
        self.assertEqual({p.name for p in got}, {k.signed_name(V, s) for s in k.ABI})
        self.assertEqual({p.name for p in (self.tmp / "ra").iterdir()}, {p.name for p in got})
        # Gói đã ký không được đi vào bước ký lần nữa.
        shutil.copy(got[0], self.src / k.unsigned_name(V, "universal"))
        with self.assertRaisesRegex(k.Loi, "đã có chữ ký"):
            self.check()

    def test_kiem_bo_goi_da_ky(self) -> None:
        out = self.tmp / "ra"
        self.sign(self.cert, self.keystore_b64, self.password)
        (out / "goi-khac.zip").write_bytes(b"x")

        def check() -> None:
            k.check_signed_set(self.tools, out, V, BUILD, self.cert)

        check()
        arm64, x64 = (out / k.signed_name(V, s) for s in ("arm64", "x64"))
        good = arm64.read_bytes()
        # Artifact khác đè lên: gói chưa ký, rồi gói ký đúng nhưng của kiến trúc khác, rồi một gói thừa.
        shutil.copy(self.src / k.unsigned_name(V, "arm64"), arm64)
        with self.assertRaisesRegex(k.Loi, "chữ ký không hợp lệ"):
            check()
        shutil.copy(x64, arm64)
        with self.assertRaisesRegex(k.Loi, "versionCode"):
            check()
        arm64.write_bytes(good)
        (out / "la.APK").write_bytes(b"x")
        with self.assertRaisesRegex(k.Loi, "la.APK"):
            check()

    def test_sai_chung_thu_thi_xoa_dau_ra(self) -> None:
        with self.assertRaisesRegex(k.Loi, "ký bằng chứng thư"):
            self.sign("0" * 64, self.keystore_b64, self.password)
        self.assert_no_output()

    def test_sai_mat_khau_hoac_alias_thi_khong_ra_goi(self) -> None:
        other, cert = self.make_key("khac")
        wrong = "sai-" + self.password
        for want, store, password in ((self.cert, self.keystore_b64, wrong), (cert, other, self.password)):
            with self.assertRaisesRegex(k.Loi, "ký thất bại") as c:
                self.sign(want, store, password)
            self.assertNotIn(password, str(c.exception))
            self.assert_no_output()

    def test_goi_bi_sua_sau_khi_ky(self) -> None:
        apk = self.sign(self.cert, self.keystore_b64, self.password)[0]
        data = bytearray(apk.read_bytes())
        data[40] ^= 1
        apk.write_bytes(data)
        with self.assertRaisesRegex(k.Loi, "chữ ký không hợp lệ"):
            k.check_signed(self.tools, apk, self.cert)

    def test_apksigner_la_thi_dung(self) -> None:
        with mock.patch.object(k, "APKSIGNER_JAR_SHA256", "0" * 64), self.assertRaisesRegex(k.Loi, "mã băm"):
            k.tool_dir()

    def test_tien_trinh_con_khong_thay_khoa(self) -> None:
        with mock.patch.dict(os.environ, {n: "thu" for n in k.SECRET_ENV}):
            self.assertFalse(set(k.SECRET_ENV) & set(k.child_env()))

    def test_ten_goi_khop_gradle(self) -> None:
        gradle = (ROOT / "app/android/app/build.gradle").read_text(encoding="utf-8")
        self.assertIn(f'applicationId "{k.PACKAGE}"', gradle)
        for name, abi in (("x86_64", "x64"), ("armeabi-v7a", "armv7"), ("arm64-v8a", "arm64")):
            self.assertIn(f'"{name}": {k.ABI[abi]}', gradle)
        k.read_version(ROOT / "app/pubspec.yaml")


if __name__ == "__main__":
    unittest.main()
