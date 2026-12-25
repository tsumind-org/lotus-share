//! Khoá công khai updater, ghim lúc dựng (ADR-0004 mục 2.3, 6; `APP_INTEGRITY.md` 2.7.1).
//!
//! KHÔNG tải JWKS lúc chạy, không biến môi trường/tham số/tệp cấu hình nào thêm được khoá: mỗi đường như vậy là một lối
//! vòng qua phép kiểm. Xoay khoá = phát hành bản ghim cả hai `kid` TRƯỚC khi workflow ký bằng khoá mới.

/// Một khoá Ed25519 ghim: `kid` và 32 byte khoá thô (trường `x` của JWK).
pub type PinnedKey = (&'static str, [u8; 32]);

/// `kid` của khoá updater đang ký (tạo 09/12/2026 bằng `scripts/tao-khoa-updater.sh`, khoá riêng chỉ ở secret
/// `LOTUS_UPDATER_KEY` của Environment `release`).
pub const KID_2026: &str = "lotus-share-updater-2026";

/// Khoá ghim của bản phát hành. `data/updater/jwks.json` là bản chép khoá công khai - test đỏ khi hai nơi lệch nhau
/// (workflow ký đối chiếu khoá suy ra từ secret với tệp đó trước khi ký). Danh sách rỗng ⇒ fail closed: không cài gì.
pub const UPDATER: &[PinnedKey] = &[(
    KID_2026,
    [
        0x71, 0x38, 0x0a, 0x0a, 0xe1, 0xc7, 0x50, 0x1b, 0x6e, 0xd1, 0xb4, 0x2a, 0x71, 0xb8, 0xcd,
        0xff, 0x51, 0x18, 0x6b, 0x1e, 0x37, 0xd7, 0x6f, 0xf0, 0xcd, 0x4a, 0x07, 0xd2, 0xdd, 0xaa,
        0xd0, 0x83,
    ],
)];

/// Khoá công khai của bản kê phiên bản chung (`APP_INTEGRITY.md` 2.1; dùng ở [`super::versions`]): `x` trong
/// `https://tsumind.com/.well-known/tsudev/versions-jwks.json`, đọc 25/12/2026, trùng khoá các sản phẩm khác đã ghim. TMNC-EXCEPTION: XD-0062
/// `data/versions/jwks.json` là bản chép tệp đó - test đỏ khi hai nơi lệch nhau. Không ghim `tsu-versions-2026` (đã thu hồi).
/// Tách hẳn khỏi [`UPDATER`]: khoá này chỉ nói "có bản mới", không bao giờ cho phép cài gói.
pub const VERSIONS: &[PinnedKey] = &[(
    "tsu-versions-2026b",
    [
        0xe9, 0x62, 0xfe, 0xc2, 0x87, 0x26, 0x84, 0x92, 0xbf, 0x50, 0xb2, 0x30, 0xcb, 0xd5, 0x14,
        0x71, 0xe7, 0x40, 0x29, 0x3e, 0x63, 0x25, 0x9d, 0xed, 0x10, 0x89, 0x62, 0xca, 0xd5, 0x64,
        0xe2, 0xad,
    ],
)];

/// Khoá của `kid`, nếu đã ghim.
#[must_use]
pub fn find<'a>(keys: &'a [PinnedKey], kid: &str) -> Option<&'a [u8; 32]> {
    keys.iter().find(|(k, _)| *k == kid).map(|(_, key)| key)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kiem_khop(jwks: &str, pinned: &[PinnedKey], name: &str) {
        let jwks: serde_json::Value = serde_json::from_str(jwks).unwrap();
        let keys = jwks["keys"].as_array().unwrap();
        assert!(!keys.is_empty(), "{name} rỗng");
        assert_eq!(
            keys.len(),
            pinned.len(),
            "khoá công bố ({name}) và khoá ghim lệch nhau"
        );
        for jwk in keys {
            assert_eq!(jwk["kty"], "OKP");
            assert_eq!(jwk["crv"], "Ed25519");
            assert_eq!(jwk["alg"], "EdDSA");
            let kid = jwk["kid"].as_str().unwrap();
            let x = crate::util::base64::decode(jwk["x"].as_str().unwrap()).unwrap();
            assert_eq!(
                find(pinned, kid).map(<[u8; 32]>::as_slice),
                Some(x.as_slice()),
                "khoá ghim cho `{kid}` lệch {name}"
            );
        }
    }

    #[test]
    fn khoa_ghim_khop_jwks() {
        kiem_khop(
            include_str!("../../../../data/updater/jwks.json"),
            UPDATER,
            "data/updater/jwks.json",
        );
        kiem_khop(
            include_str!("../../../../data/versions/jwks.json"),
            VERSIONS,
            "data/versions/jwks.json",
        );
    }

    #[test]
    fn hai_loai_khoa_khong_dung_chung() {
        for (kid, key) in VERSIONS {
            assert!(find(UPDATER, kid).is_none());
            assert!(UPDATER.iter().all(|(_, k)| k != key));
        }
        assert!(find(VERSIONS, "tsu-versions-2026").is_none(), "đã thu hồi");
    }

    #[test]
    fn kid_la_khong_co_khoa() {
        assert!(find(UPDATER, "lotus-share-updater-2025").is_none());
        assert!(find(UPDATER, "").is_none());
        assert!(find(&[], KID_2026).is_none());
    }
}
