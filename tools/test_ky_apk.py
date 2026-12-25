#!/usr/bin/env python3
"""Test phần kiểm gói vào của `tools/ky_apk.py` bằng bốn APK rỗng tự sinh. Không tạo và không dùng khoá nào.

Chạy: `ANDROID_HOME=<sdk> JAVA_HOME=<jdk> python3 -I tools/test_ky_apk.py` (cần build-tools ghim trong ky_apk.py, một platform).
"""

from __future__ import annotations

import os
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

    @classmethod
    def setUpClass(cls) -> None:
        cls.base = Path(tempfile.mkdtemp(prefix="test-ky-apk-"))
        cls.tools = k.tool_dir()
        (cls.base / "goc").mkdir()
        for suffix, abi in k.ABI.items():
            cls.make_apk(cls.base / "goc" / k.unsigned_name(V, suffix), k.PACKAGE, BUILD * 10 + abi)

    @classmethod
    def tearDownClass(cls) -> None:
        shutil.rmtree(cls.base)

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
