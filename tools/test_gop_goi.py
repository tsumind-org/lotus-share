#!/usr/bin/env python3
"""Test `tools/gop_goi.py`. Chạy: `python3 -I tools/test_gop_goi.py`."""

from __future__ import annotations

import contextlib
import fnmatch
import hashlib
import io
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gop_goi as g  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
V = "26.12.3101"


class GopGoi(unittest.TestCase):
    def setUp(self) -> None:
        t = tempfile.TemporaryDirectory(prefix="test-gop-goi-")
        self.addCleanup(t.cleanup)
        self.src, self.out = Path(t.name) / "vao", Path(t.name) / "dist"
        for artifact, names in g.GOI.items():
            for n in names:
                self.put(artifact, n.replace("{v}", V))

    def put(self, artifact: str, name: str, data: bytes = b"") -> Path:
        p = self.src / artifact / name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(data or f"{artifact}/{name}".encode())
        return p

    def put_descriptor(self, pkg: Path) -> None:
        data = pkg.read_bytes()
        name = f"lotus-share_{V}_update-windows-x64.json"
        self.put(g.MO_TA, name, json.dumps({"asset": pkg.name, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}).encode())
        self.put(g.MO_TA, f"{name}.sig")

    def run_it(self, *required: str) -> list[str]:
        with contextlib.redirect_stdout(io.StringIO()):
            return g.run(self.src, self.out, V, list(required))

    def refuse(self, message: str, *required: str) -> None:
        with self.assertRaisesRegex(g.Loi, message):
            self.run_it(*required)
        self.assertFalse(self.out.exists() and any(self.out.iterdir()), "từ chối thì không chuyển tệp nào")

    def test_du_goi(self) -> None:
        self.put_descriptor(self.src / "windows" / f"lotus-share_{V}_windows-x64-setup.exe")
        self.put(g.BO_QUA, f"lotus-share_{V}_android-x64_chua-ky.apk")
        names = self.run_it(*g.GOI)
        self.assertEqual(len(names), sum(map(len, g.GOI.values())) + 2)
        self.assertEqual({p.name for p in self.out.iterdir()}, set(names))
        self.assertFalse([n for n in names if "chua-ky" in n])

    def test_job_khac_de_bo_cai(self) -> None:
        self.put("cli-ubuntu-22.04-arm", f"lotus-share_{V}_windows-x64-setup.exe", b"xau")
        self.refuse("thừa")

    def test_artifact_la(self) -> None:
        self.put("zz", f"lotus-share_{V}_windows-x64-setup.exe", b"xau")
        self.refuse("artifact lạ")

    def test_thieu_tep_va_thieu_artifact(self) -> None:
        for p in (self.src / "linux-arm64").iterdir():
            p.unlink()
        self.refuse("thiếu")
        (self.src / "linux-arm64").rmdir()
        self.refuse("thiếu artifact bắt buộc", "linux-arm64")
        self.run_it("windows", "linux")

    def test_thu_muc_con_va_lien_ket(self) -> None:
        self.put("linux", "con/tep")
        self.refuse("không phải tệp thường")
        (self.src / "linux" / "con" / "tep").unlink()
        (self.src / "linux" / "con").rmdir()
        p = self.src / "linux" / f"lotus-share_{V}_linux-x64.tar.gz"
        p.unlink()
        p.symlink_to("/etc/hostname")
        self.refuse("không phải tệp thường")

    def test_mo_ta_la(self) -> None:
        self.put(g.MO_TA, f"lotus-share_{V}_update-windows-x64.json", b"{}")
        self.refuse("thiếu")
        self.put(g.MO_TA, f"lotus-share_{V}_update-windows-x64.json.sig")
        self.put(g.MO_TA, f"lotus-share_{V}_windows-x64.zip")
        self.refuse("thừa")

    def test_khong_de_tep_san_co(self) -> None:
        self.out.mkdir()
        old = self.out / f"lotus-share_{V}_android-x64.apk"
        old.write_bytes(b"da ky")
        with self.assertRaisesRegex(g.Loi, "đã có sẵn"):
            self.run_it()
        self.assertEqual([p.name for p in self.out.iterdir()], [old.name])
        self.assertEqual(old.read_bytes(), b"da ky")

    def test_goi_doi_sau_khi_ky(self) -> None:
        pkg = self.src / "windows" / f"lotus-share_{V}_windows-x64-setup.exe"
        self.put_descriptor(pkg)
        pkg.write_bytes(b"x" * len(pkg.read_bytes()))  # cùng cỡ, khác nội dung
        with self.assertRaisesRegex(g.Loi, "khác gói lúc ký"):
            self.run_it()

    def test_phien_ban_sai(self) -> None:
        with self.assertRaisesRegex(g.Loi, "sai khuôn"):
            g.run(self.src, self.out, "26.12.3101/..", [])

    def test_ten_khop_workflow_va_dich_cap_nhat(self) -> None:
        wf = (ROOT / ".github/workflows/release-lotus.yml").read_text(encoding="utf-8")
        cli = re.findall(r"^          - os: (\S+)\n", wf[wf.index("\n  cli:"):wf.index("\n  cli-windows-arm64:")], re.MULTILINE)
        uploaded = {n for n in re.findall(r"upload-artifact@\S+ # \S+\n(?:        if: .*\n)?        with:\n          name: (.+)", wf)
                    if "${{" not in n} | {f"cli-{o}" for o in cli}
        self.assertEqual(uploaded, set(g.GOI) | {g.MO_TA, g.BO_QUA})
        self.assertNotIn("merge-multiple", wf)
        names = {n for v in g.GOI.values() for n in v}
        for d in json.loads((ROOT / "data/updater/dich.json").read_text(encoding="utf-8"))["dich"]:
            self.assertIn(d["asset"], names)

    def test_nhan_mo_ta_cua_moi_dich(self) -> None:
        """Mọi đích ở `data/updater/dich.json` (kể cả `cli-*`) sinh mô tả mà bước gom nhận."""
        for d in json.loads((ROOT / "data/updater/dich.json").read_text(encoding="utf-8"))["dich"]:
            asset = d["asset"].replace("{v}", V)
            pkg = next(self.src.glob(f"*/{asset}"))
            data = pkg.read_bytes()
            name = f"lotus-share_{V}_update-{d['platform']}-{d['arch']}.json"
            self.put(g.MO_TA, name, json.dumps({"asset": asset, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}).encode())
            self.put(g.MO_TA, f"{name}.sig")
        self.run_it(g.MO_TA)

    def test_mau_tai_luon_khop_nhieu_artifact(self) -> None:
        """`download-artifact` khớp đúng một artifact thì bỏ thư mục mang tên artifact, `gop_goi` coi tệp là artifact lạ."""
        text = (ROOT / ".github/workflows/release-lotus.yml").read_text(encoding="utf-8")
        patterns = re.findall(r"^ +pattern: *(.+)$", text, re.M)
        self.assertTrue(patterns)
        always = [n for n in g.GOI if n not in ("windows-arm64", "linux-arm64", "cli-windows-11-arm")]
        for p in patterns:
            globs = p.strip("'\"").strip("{}").split(",")
            hit = [n for n in always if any(fnmatch.fnmatchcase(n, x) for x in globs)]
            self.assertGreater(len(hit), 1, f"mẫu {p} chỉ khớp {hit}")


if __name__ == "__main__":
    unittest.main()
