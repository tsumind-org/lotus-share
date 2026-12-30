"""Tạm: vá mã nguồn cho bản thử - khoá sinh tại chỗ, tải gói từ máy chủ HTTP của máy chạy CI."""
import base64
import json
import re
import sys
from pathlib import Path

cert_cu, cert_moi, pub_hex = sys.argv[1:4]


def thay(tep: str, cu: str, moi: str) -> None:
    p = Path(tep)
    s, n = re.subn(cu, lambda _: moi, p.read_text(), flags=re.S)
    assert n == 1, (tep, cu, n)
    p.write_text(s)


kt = "app/android/app/src/main/kotlin/org/localsend/localsend_app/UpdateInstaller.kt"
thay(kt, r'PINNED_CERT_SHA256 = "[0-9a-f]{64}"', f'PINNED_CERT_SHA256 = "{cert_cu}"')
thay(kt, r'SUCCESSOR_CERT_SHA256 = "[0-9a-f]{64}"', f'SUCCESSOR_CERT_SHA256 = "{cert_moi}"')
pub = bytes.fromhex(pub_hex)
assert len(pub) == 32
thay("packages/core/src/update/keys.rs", r"&\[\(\s*KID_2026,\s*\[.*?\],\s*\)\];", "&[(KID_2026, [" + ",".join(map(str, pub)) + "])];")
thay("packages/core/src/update/mod.rs", r'RELEASE_BASE: &str = "[^"]+"', 'RELEASE_BASE: &str = "http://10.0.2.2:8099"')
thay("packages/core/src/update/mod.rs", r"keys: keys::UPDATER,\s*https_only: true", "keys: keys::UPDATER, https_only: false")
x = base64.urlsafe_b64encode(pub).rstrip(b"=").decode()
Path("jwks-thu.json").write_text(
    json.dumps({"keys": [{"kty": "OKP", "crv": "Ed25519", "alg": "EdDSA", "kid": "lotus-share-updater-2026", "x": x}]})
)
