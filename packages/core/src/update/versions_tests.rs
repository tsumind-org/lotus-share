//! Ca bắt buộc của `APP_INTEGRITY.md` mục 6 cho cổng phiên bản, ở mức lõi.

use super::*;
use crate::update::tests::{pinned, route, serve, sign, sign_with, sk};
use serde_json::json;
use std::collections::HashMap;

const NOW: i64 = 1_798_212_318;
const DAY: i64 = 86_400;
const CUR: &str = "26.12.2502";
const NEW: &str = "26.12.3001";

fn signed(body: &Value) -> SignedManifest {
    let body = body.to_string();
    let sig = String::from_utf8(sign(body.as_bytes())).unwrap();
    SignedManifest { body, sig }
}

fn body(issued: i64, expires: i64, github: &Value) -> Value {
    json!({
        "v": 1, "issued_at": issued, "expires_at": expires,
        "products": {
            "san-pham-khac": "kiểu lạ",
            "lotus-share": { "channels": { "github": github } },
        }
    })
}

fn manifest(github: &Value) -> SignedManifest {
    signed(&body(NOW, NOW + 7 * DAY, github))
}

fn eval(m: &SignedManifest, platform: &str) -> Option<Status> {
    evaluate_with(m, &pinned(), NOW, "github", platform, CUR)
}

fn behind(m: &SignedManifest, platform: &str) -> Option<u32> {
    eval(m, platform).map(|s| s.behind)
}

#[test]
fn ban_cu_thay_yeu_cau_cap_nhat() {
    let m = manifest(&json!({"latest": NEW, "recent": [NEW, CUR]}));
    assert_eq!(
        eval(&m, "windows"),
        Some(Status {
            latest: NEW.into(),
            behind: 1,
            must_update: true
        })
    );
    assert_eq!(
        behind(&manifest(&json!({"latest": CUR})), "windows"),
        Some(0)
    );
    // Bản đang chạy mới hơn bản kê (vừa phát hành, bản kê chưa nâng).
    assert_eq!(
        behind(&manifest(&json!({"latest": "26.11.1901"})), "windows"),
        Some(0)
    );
}

#[test]
fn dem_so_ban_cham() {
    let at = |recent: Value| {
        behind(
            &manifest(&json!({"latest": NEW, "recent": recent})),
            "windows",
        )
    };
    assert_eq!(at(json!([NEW, "26.12.2801", CUR])), Some(2));
    // Trùng, sai kiểu, lớn hơn `latest` đều không tính; đang cũ thì luôn ít nhất 1.
    assert_eq!(at(json!([NEW, NEW, 5, "x", "99.1.0101"])), Some(1));
    assert_eq!(at(json!([])), Some(1));
    assert_eq!(at(json!("x")), Some(1));
    assert_eq!(
        behind(&manifest(&json!({"latest": NEW})), "windows"),
        Some(1)
    );
}

#[test]
fn chot_chan_theo_kenh_va_nen_tang() {
    let m = signed(&json!({
        "v": 1, "issued_at": NOW, "expires_at": NOW + DAY,
        "products": {"lotus-share": {"channels": {
            "github": {"latest": CUR, "platforms": {
                "windows": {"latest": NEW},
                "macos": {"latest": CUR, "paused": true},
                "ios": {"paused": true},
            }},
            "play": {"latest": NEW},
        }}}
    }));
    assert_eq!(behind(&m, "windows"), Some(1));
    assert_eq!(behind(&m, "macos"), Some(0));
    assert_eq!(
        behind(&m, "linux"),
        Some(0),
        "không có mục nền tảng ⇒ `latest` của kênh"
    );
    assert_eq!(
        eval(&m, "ios"),
        None,
        "mục nền tảng thiếu `latest` ⇒ không lùi về kênh"
    );
    let at = |ch| evaluate_with(&m, &pinned(), NOW, ch, "windows", CUR);
    assert_eq!(at("play").unwrap().behind, 1);
    assert_eq!(at("scoop"), None, "kênh chưa có mục ⇒ không biết");
}

#[test]
fn app_store_chi_khoa_khi_duoi_min() {
    let at = |ch: &str, entry: Value| {
        let m = signed(&json!({
            "v": 1, "issued_at": NOW, "expires_at": NOW + DAY,
            "products": {"lotus-share": {"channels": {ch: entry}}}
        }));
        evaluate_with(&m, &pinned(), NOW, ch, "ios", CUR).map(|s| (s.behind, s.must_update))
    };
    let store = |entry| at("appstore", entry);
    assert_eq!(store(json!({"latest": NEW})), Some((1, false)));
    assert_eq!(store(json!({"latest": NEW, "min": CUR})), Some((1, false)));
    assert_eq!(
        store(json!({"latest": NEW, "min": "26.12.2801"})),
        Some((1, true))
    );
    assert_eq!(store(json!({"latest": NEW, "min": NEW})), Some((1, true)));
    assert_eq!(store(json!({"latest": CUR, "min": CUR})), Some((0, false)));
    // `min` hỏng hoặc cao hơn `latest`: không khoá.
    for min in [json!(5), json!("x"), json!("99.1.0101"), json!(null)] {
        assert_eq!(
            store(json!({"latest": NEW, "min": min})),
            Some((1, false)),
            "{min}"
        );
    }
    assert_eq!(
        store(json!({"latest": NEW, "platforms": {"ios": {"latest": NEW, "min": NEW}}})),
        Some((1, true))
    );
    // Kênh khác không đọc `min`: có bản mới là khoá.
    assert_eq!(
        at("github", json!({"latest": NEW, "min": CUR})),
        Some((1, true))
    );
}

#[test]
fn chu_ky_sai_thi_bo() {
    let good = manifest(&json!({"latest": NEW}));
    assert!(eval(&good, "windows").is_some());

    let tampered = SignedManifest {
        body: good.body.replace(NEW, "26.12.3002"),
        ..good.clone()
    };
    assert_eq!(eval(&tampered, "windows"), None);

    for (key, header) in [
        (sk(8), r#"{"alg":"EdDSA","kid":"thu"}"#),
        (sk(7), r#"{"alg":"EdDSA","kid":"tsu-versions-2026"}"#),
        (sk(7), r#"{"alg":"none","kid":"thu"}"#),
        (sk(7), r#"{"alg":"EdDSA","kid":"thu","crit":["x"]}"#),
    ] {
        let sig = String::from_utf8(sign_with(good.body.as_bytes(), &key, header)).unwrap();
        let m = SignedManifest {
            sig,
            ..good.clone()
        };
        assert_eq!(eval(&m, "windows"), None, "{header}");
    }
    assert_eq!(
        evaluate_with(&good, &[], NOW, "github", "windows", CUR),
        None
    );
    // Khoá thử không được khoá ghim thật chấp nhận.
    assert_eq!(evaluate(&good, "github", "windows", CUR), None);
}

#[test]
fn het_han_hoac_cua_so_sai_thi_bo() {
    let gh = json!({"latest": NEW});
    let at = |issued, expires| eval(&signed(&body(issued, expires, &gh)), "windows").is_some();
    assert!(at(NOW - DAY, NOW + 1));
    assert!(!at(NOW - DAY, NOW), "hết hạn đúng lúc này");
    assert!(!at(NOW, NOW + 7 * DAY + 1), "cửa sổ dài hơn 7 ngày");
    assert!(!at(NOW + DAY, NOW + 1), "cửa sổ âm");
    assert!(!at(i64::MIN, i64::MAX), "tràn số");
}

#[test]
fn lieu_do_sai_thi_khong_biet() {
    let mut v2 = body(NOW, NOW + DAY, &json!({"latest": NEW}));
    v2["v"] = json!(2);
    assert_eq!(eval(&signed(&v2), "windows"), None);
    for gh in [
        json!({}),
        json!("x"),
        json!({"latest": 5}),
        json!({"latest": "26.12"}),
        json!({"latest": "../x"}),
    ] {
        assert_eq!(eval(&manifest(&gh), "windows"), None, "{gh}");
    }
    let m = manifest(&json!({"latest": NEW}));
    assert_eq!(
        evaluate_with(&m, &pinned(), NOW, "github", "windows", "tự dựng"),
        None
    );
}

#[test]
fn chong_phat_lai_ban_ke_cu() {
    let gh = json!({"latest": NEW});
    let at = |issued| signed(&body(issued, issued + 7 * DAY, &gh));
    let take = |fresh: &SignedManifest, cached: Option<&SignedManifest>| {
        accept(fresh.clone(), cached, &pinned(), NOW).is_some()
    };
    let (old, new) = (at(NOW - 2 * DAY), at(NOW - DAY));
    assert!(take(&new, Some(&old)));
    assert!(take(&new, Some(&new)));
    assert!(!take(&old, Some(&new)), "ký trước bản đã đệm");
    assert!(take(&old, None));
    // Bản đệm hỏng không chặn bản mới.
    let broken = SignedManifest {
        body: "x".into(),
        sig: "y".into(),
    };
    assert!(take(&old, Some(&broken)));
    // Bản đệm đã hết hạn vẫn là mốc chống phát lại.
    let short = signed(&body(NOW - DAY, NOW - 10, &gh));
    assert!(!take(&old, Some(&short)));
}

#[tokio::test]
async fn tai_qua_mang() {
    let m = manifest(&json!({"latest": NEW}));
    let routes = |body: &[u8], sig: &[u8]| {
        HashMap::from([
            ("/versions.json".to_owned(), route(body)),
            ("/versions.json.sig".to_owned(), route(sig)),
        ])
    };
    let get = |base: String| async move {
        refresh_with(
            &format!("{base}/versions.json"),
            false,
            &pinned(),
            NOW,
            None,
        )
        .await
    };
    let ok = serve(routes(m.body.as_bytes(), m.sig.as_bytes())).await;
    assert_eq!(get(ok.clone()).await, Some(m.clone()));
    let bad = serve(routes(b"{}", m.sig.as_bytes())).await;
    assert_eq!(get(bad).await, None);
    let big = serve(routes(
        &vec![b' '; MAX_MANIFEST_BYTES + 1],
        m.sig.as_bytes(),
    ))
    .await;
    assert_eq!(get(big).await, None);
    assert_eq!(get(serve(HashMap::new()).await).await, None);
    // Bản phát hành chỉ nhận HTTPS.
    let url = format!("{ok}/versions.json");
    assert_eq!(refresh_with(&url, true, &pinned(), NOW, None).await, None);
}

/// Bản kê đang phục vụ thật (chạy tay: `cargo test --features full ban_ke_that -- --ignored`).
#[tokio::test]
#[ignore = "cần Internet"]
async fn ban_ke_that() {
    let m = refresh(None)
        .await
        .expect("tải + kiểm chữ ký bằng khoá ghim");
    for ch in ["github", "scoop"] {
        let s = evaluate(&m, ch, "windows", "26.11.1901").expect(ch);
        assert!(s.behind >= 1, "{s:?}");
        println!("{ch}: {s:?}");
    }
}
