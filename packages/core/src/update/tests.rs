//! Sáu ca bắt buộc của `APP_INTEGRITY.md` 2.7 ở mức lõi (ADR-0004 mục 5): (a) hợp lệ, (b) SHA-256/cỡ sai, (c) chữ ký sai /
//! `kid` lạ / `alg` khác / khoá rỗng, (d) phiên bản không mới hơn, (e) huỷ giữa chừng, (f) mô tả ký đúng nhưng `version` ≠
//! `latest` - mọi ca dừng đều không để lại tệp tạm. Thêm: `asset`/`platform`/`arch` lệch, trường lạ, `latest` sai cú pháp.
//! Máy chủ HTTP thử viết tay trên `127.0.0.1` (không thêm phụ thuộc).

use super::*;
use ed25519_dalek::{Signer, SigningKey};
use std::collections::HashMap;
use std::sync::Arc;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpListener;

const CUR: &str = "26.11.1901";
const NEW: &str = "26.12.1001";
const T: Target = Target::WindowsX64;
const KID: &str = "thu";

pub(super) fn sk(seed: u8) -> SigningKey {
    SigningKey::from_bytes(&[seed; 32])
}

pub(super) fn pinned() -> Vec<PinnedKey> {
    vec![(KID, sk(7).verifying_key().to_bytes())]
}

pub(super) fn sign_with(body: &[u8], key: &SigningKey, header: &str) -> Vec<u8> {
    let h = base64::encode(header);
    let s = key.sign(format!("{h}.{}", base64::encode(body)).as_bytes());
    format!("{h}..{}", base64::encode(s.to_bytes())).into_bytes()
}

pub(super) fn sign(body: &[u8]) -> Vec<u8> {
    sign_with(body, &sk(7), &format!(r#"{{"alg":"EdDSA","kid":"{KID}"}}"#))
}

fn sha(b: &[u8]) -> String {
    crate::crypto::hash::sha256_hex(b)
}

fn descriptor_for(target: Target, version: &str, size: u64, sha256: &str) -> Vec<u8> {
    serde_json::json!({
        "v": 1,
        "product": PRODUCT,
        "platform": target.platform(),
        "arch": target.arch(),
        "version": version,
        "asset": target.asset_name(version),
        "size": size,
        "sha256": sha256,
    })
    .to_string()
    .into_bytes()
}

fn descriptor(version: &str, pkg: &[u8]) -> Vec<u8> {
    descriptor_for(T, version, pkg.len() as u64, &sha(pkg))
}

fn tmp() -> PathBuf {
    let d = std::env::temp_dir().join(format!("lotus-update-test-{}", uuid::Uuid::new_v4()));
    std::fs::create_dir_all(&d).unwrap();
    d
}

fn files(dir: &Path) -> Vec<String> {
    // `unwrap`: thư mục biến mất không được tính là "không còn tệp tạm".
    let mut v: Vec<String> = std::fs::read_dir(dir)
        .unwrap()
        .flatten()
        .map(|e| e.file_name().to_string_lossy().into_owned())
        .collect();
    v.sort();
    v
}

#[derive(Clone)]
pub(super) struct Route {
    body: Vec<u8>,
    /// Gửi ngần này byte rồi treo (thử Huỷ).
    stall_after: Option<usize>,
}

/// Máy chủ HTTP/1.1 tối giản: mỗi kết nối một yêu cầu, `Connection: close`. Đường không có ⇒ 404.
pub(super) async fn serve(routes: HashMap<String, Route>) -> String {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let routes = Arc::new(routes);
    tokio::spawn(async move {
        loop {
            let Ok((mut sock, _)) = listener.accept().await else {
                return;
            };
            let routes = routes.clone();
            tokio::spawn(async move {
                let mut req = Vec::new();
                let mut buf = [0u8; 1024];
                while !req.windows(4).any(|w| w == b"\r\n\r\n") {
                    let Ok(n) = sock.read(&mut buf).await else {
                        return;
                    };
                    if n == 0 {
                        return;
                    }
                    req.extend_from_slice(&buf[..n]);
                }
                let line = String::from_utf8_lossy(&req);
                let path = line.split_whitespace().nth(1).unwrap_or("").to_owned();
                let Some(r) = routes.get(&path) else {
                    let _ = sock
                        .write_all(b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
                        .await;
                    return;
                };
                let head = format!(
                    "HTTP/1.1 200 OK\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
                    r.body.len()
                );
                let _ = sock.write_all(head.as_bytes()).await;
                match r.stall_after {
                    Some(n) => {
                        let _ = sock.write_all(&r.body[..n]).await;
                        let _ = sock.flush().await;
                        tokio::time::sleep(Duration::from_secs(60)).await;
                    }
                    None => {
                        let _ = sock.write_all(&r.body).await;
                    }
                }
            });
        }
    });
    format!("http://{addr}")
}

pub(super) fn route(body: &[u8]) -> Route {
    Route {
        body: body.to_vec(),
        stall_after: None,
    }
}

/// Dựng bộ đường cho một bản phát hành `version` với mô tả `desc` (ký bằng `sig`) và gói `pkg`.
fn release(
    version: &str,
    target: Target,
    desc: &[u8],
    sig: &[u8],
    pkg: Route,
) -> HashMap<String, Route> {
    let d = target.descriptor_name(version);
    HashMap::from([
        (format!("/v{version}/{d}"), route(desc)),
        (format!("/v{version}/{d}.sig"), route(sig)),
        (format!("/v{version}/{}", target.asset_name(version)), pkg),
    ])
}

async fn run_fetch(
    base: &str,
    keys: &[PinnedKey],
    dir: &Path,
    latest: &str,
    cancel: &CancellationToken,
) -> Result<VerifiedPackage, UpdateError> {
    let ep = Endpoints {
        base,
        keys,
        https_only: false,
    };
    let mut seen = Vec::new();
    let r = fetch_with(&ep, dir, T, latest, CUR, cancel, &mut |a, b| {
        seen.push((a, b))
    })
    .await;
    if let Ok(v) = &r {
        assert_eq!(
            seen.last(),
            Some(&(v.package.size, v.package.size)),
            "tiến trình tới 100%"
        );
    }
    r
}

// (a) Gói hợp lệ ⇒ trả tệp đã kiểm, handle đọc được đúng nội dung, không còn `.part`.
#[tokio::test]
async fn a_goi_hop_le() {
    let pkg = b"bo cai thu".repeat(5000);
    let desc = descriptor(NEW, &pkg);
    let base = serve(release(NEW, T, &desc, &sign(&desc), route(&pkg))).await;
    let dir = tmp();
    let mut v = run_fetch(&base, &pinned(), &dir, NEW, &CancellationToken::new())
        .await
        .unwrap();
    assert_eq!(v.package.version, NEW);
    assert_eq!(v.path, dir.join(T.asset_name(NEW)));
    let mut got = Vec::new();
    v.file.read_to_end(&mut got).unwrap();
    assert_eq!(got, pkg);
    assert_eq!(files(&dir), vec![T.asset_name(NEW)]);
}

// (b) SHA-256 sai, gói dài hơn hoặc ngắn hơn `size` ⇒ dừng, không còn tệp tạm.
#[tokio::test]
async fn b_bam_hoac_co_sai() {
    let pkg = b"goi that".repeat(1000);
    let cases: [(Vec<u8>, Vec<u8>, UpdateError); 3] = [
        // Mô tả khai băm của gói khác.
        (
            descriptor_for(T, NEW, pkg.len() as u64, &sha(b"khac")),
            pkg.clone(),
            UpdateError::HashMismatch,
        ),
        // Máy chủ trả dài hơn `size`.
        (
            descriptor(NEW, &pkg),
            [pkg.as_slice(), b"thua"].concat(),
            UpdateError::TooLarge,
        ),
        // Máy chủ trả ngắn hơn `size`.
        (
            descriptor(NEW, &pkg),
            pkg[..pkg.len() - 1].to_vec(),
            UpdateError::HashMismatch,
        ),
    ];
    for (desc, served, want) in cases {
        let base = serve(release(NEW, T, &desc, &sign(&desc), route(&served))).await;
        let dir = tmp();
        let r = run_fetch(&base, &pinned(), &dir, NEW, &CancellationToken::new()).await;
        assert_eq!(r.unwrap_err(), want);
        assert!(files(&dir).is_empty(), "{:?}", files(&dir));
    }
}

// (b) Gói khai vượt trần 512 MiB ⇒ từ chối trước khi tải.
#[test]
fn b_vuot_tran_co() {
    let desc = descriptor_for(T, NEW, MAX_PACKAGE_BYTES + 1, &sha(b"x"));
    assert_eq!(
        verify_descriptor_with(&desc, &sign(&desc), &pinned(), T, NEW, CUR),
        Err(UpdateError::TooLarge)
    );
    let big = vec![b' '; MAX_DESCRIPTOR_BYTES + 1];
    assert_eq!(
        verify_descriptor_with(&big, &sign(&big), &pinned(), T, NEW, CUR),
        Err(UpdateError::TooLarge)
    );
    let desc = descriptor(NEW, b"x");
    let long_sig = vec![b'a'; MAX_SIGNATURE_BYTES + 1];
    assert_eq!(
        verify_descriptor_with(&desc, &long_sig, &pinned(), T, NEW, CUR),
        Err(UpdateError::TooLarge)
    );
}

// (c) Chữ ký sai, `kid` lạ, `alg` khác, `crit`, khoá rỗng, chữ ký hỏng ⇒ dừng.
#[test]
fn c_chu_ky_khong_hop_le() {
    let desc = descriptor(NEW, b"goi");
    let ok = format!(r#"{{"alg":"EdDSA","kid":"{KID}"}}"#);
    let mut tampered = desc.clone();
    tampered[10] ^= 1;
    let cases: Vec<(Vec<u8>, Vec<u8>, Vec<PinnedKey>)> = vec![
        // Ký bằng khoá khác (kẻ chiếm GitHub không có khoá updater).
        (desc.clone(), sign_with(&desc, &sk(8), &ok), pinned()),
        // `kid` chưa ghim.
        (
            desc.clone(),
            sign_with(&desc, &sk(7), r#"{"alg":"EdDSA","kid":"la"}"#),
            pinned(),
        ),
        // Thiếu `kid`.
        (
            desc.clone(),
            sign_with(&desc, &sk(7), r#"{"alg":"EdDSA"}"#),
            pinned(),
        ),
        // Thuật toán khác / `none`.
        (
            desc.clone(),
            sign_with(&desc, &sk(7), &format!(r#"{{"alg":"none","kid":"{KID}"}}"#)),
            pinned(),
        ),
        // Header `crit` không hỗ trợ.
        (
            desc.clone(),
            sign_with(
                &desc,
                &sk(7),
                &format!(r#"{{"alg":"EdDSA","kid":"{KID}","crit":["b64"]}}"#),
            ),
            pinned(),
        ),
        // Khoá ghim rỗng ⇒ fail closed.
        (desc.clone(), sign(&desc), vec![]),
        // Nội dung bị sửa sau khi ký.
        (tampered, sign(&desc), pinned()),
        // Chữ ký không đúng dạng JWS tách.
        (desc.clone(), b"abc.def.ghi".to_vec(), pinned()),
        (desc.clone(), Vec::new(), pinned()),
    ];
    for (i, (body, sig, keys)) in cases.into_iter().enumerate() {
        assert_eq!(
            verify_descriptor_with(&body, &sig, &keys, T, NEW, CUR),
            Err(UpdateError::BadSignature),
            "ca {i}"
        );
    }
    // Đối chứng: cùng dữ liệu, chữ ký đúng ⇒ qua; dòng mới cuối `.sig` được phép.
    let mut sig = sign(&desc);
    sig.push(b'\n');
    assert!(verify_descriptor_with(&desc, &sig, &pinned(), T, NEW, CUR).is_ok());
}

// (c) Qua mạng: chữ ký sai ⇒ không tải gói, không tệp tạm.
#[tokio::test]
async fn c_chu_ky_sai_qua_mang() {
    let pkg = b"goi".to_vec();
    let desc = descriptor(NEW, &pkg);
    let base = serve(release(
        NEW,
        T,
        &desc,
        &sign_with(&desc, &sk(9), r#"{"alg":"EdDSA","kid":"thu"}"#),
        route(&pkg),
    ))
    .await;
    let dir = tmp();
    let r = run_fetch(&base, &pinned(), &dir, NEW, &CancellationToken::new()).await;
    assert_eq!(r.unwrap_err(), UpdateError::BadSignature);
    assert!(files(&dir).is_empty());
}

// (d) `latest` ≤ bản đang chạy hoặc sai cú pháp ⇒ dừng trước khi chạm mạng.
#[tokio::test]
async fn d_khong_moi_hon() {
    let dir = tmp();
    for latest in [
        CUR,
        "26.11.1801",
        "25.12.3199",
        "26.11.190",
        "v26.12.1001",
        "26.12.1001-beta",
        "26.012.1001",
        "",
        "../x",
    ] {
        let desc = descriptor(latest, b"x");
        assert_eq!(
            verify_descriptor_with(&desc, &sign(&desc), &pinned(), T, latest, CUR),
            Err(UpdateError::NotNewer),
            "{latest}"
        );
        // URL không có máy chủ: chạm mạng sẽ ra `Network`, không phải `NotNewer`.
        let r = run_fetch(
            "http://127.0.0.1:9",
            &pinned(),
            &dir,
            latest,
            &CancellationToken::new(),
        )
        .await;
        assert_eq!(r.unwrap_err(), UpdateError::NotNewer, "{latest}");
    }
    // Bản đang chạy không đọc được (bản tự dựng) ⇒ không bao giờ tự cài.
    let desc = descriptor(NEW, b"x");
    assert_eq!(
        verify_descriptor_with(&desc, &sign(&desc), &pinned(), T, NEW, "dev"),
        Err(UpdateError::NotNewer)
    );
}

// (e) Huỷ giữa lúc tải ⇒ `Cancelled`, không còn `.part`.
#[tokio::test]
async fn e_huy_giua_chung() {
    let pkg = vec![7u8; 256 * 1024];
    let desc = descriptor(NEW, &pkg);
    let base = serve(release(
        NEW,
        T,
        &desc,
        &sign(&desc),
        Route {
            body: pkg.clone(),
            stall_after: Some(64 * 1024),
        },
    ))
    .await;
    let dir = tmp();
    let cancel = CancellationToken::new();
    let ep = Endpoints {
        base: &base,
        keys: &pinned(),
        https_only: false,
    };
    let c = cancel.clone();
    let r = tokio::time::timeout(
        Duration::from_secs(20),
        fetch_with(&ep, &dir, T, NEW, CUR, &cancel, &mut |got, _| {
            if got > 0 {
                c.cancel();
            }
        }),
    )
    .await
    .expect("Huỷ phải dừng ngay, không chờ máy chủ");
    assert_eq!(r.unwrap_err(), UpdateError::Cancelled);
    assert!(files(&dir).is_empty(), "{:?}", files(&dir));
}

// (e) Huỷ khi đã tải đủ byte (đang kiểm lần cuối) vẫn là huỷ: không trả gói, không để lại tệp.
#[tokio::test]
async fn e_huy_khi_da_tai_du() {
    let pkg = vec![7u8; 256 * 1024];
    let desc = descriptor(NEW, &pkg);
    let base = serve(release(NEW, T, &desc, &sign(&desc), route(&pkg))).await;
    let dir = tmp();
    let cancel = CancellationToken::new();
    let ep = Endpoints {
        base: &base,
        keys: &pinned(),
        https_only: false,
    };
    let c = cancel.clone();
    let r = fetch_with(&ep, &dir, T, NEW, CUR, &cancel, &mut |got, total| {
        if got == total {
            c.cancel();
        }
    })
    .await;
    assert_eq!(r.unwrap_err(), UpdateError::Cancelled);
    assert!(files(&dir).is_empty(), "{:?}", files(&dir));
}

// (f) Phát lại mô tả gói (ký thật) của một bản khác `latest` ⇒ dừng.
#[test]
fn f_mo_ta_khac_latest() {
    for v in ["26.12.0501", "26.12.2001", CUR] {
        let desc = descriptor(v, b"goi cu");
        assert_eq!(
            verify_descriptor_with(&desc, &sign(&desc), &pinned(), T, NEW, CUR),
            Err(UpdateError::Mismatch),
            "{v}"
        );
    }
}

// (f) Qua mạng: máy chủ đặt mô tả của bản cũ dưới đường của bản mới.
#[tokio::test]
async fn f_phat_lai_qua_mang() {
    let pkg = b"goi cu".to_vec();
    let old = descriptor("26.12.0501", &pkg);
    let base = serve(release(NEW, T, &old, &sign(&old), route(&pkg))).await;
    let dir = tmp();
    let r = run_fetch(&base, &pinned(), &dir, NEW, &CancellationToken::new()).await;
    assert_eq!(r.unwrap_err(), UpdateError::Mismatch);
    assert!(files(&dir).is_empty());
}

// Mô tả ký đúng nhưng dành cho đích/sản phẩm khác, sai lược đồ, trường lạ ⇒ `Mismatch`.
#[test]
fn mo_ta_khong_danh_cho_ban_nay() {
    let base = serde_json::json!({
        "v": 1, "product": PRODUCT, "platform": "windows", "arch": "x64", "version": NEW,
        "asset": T.asset_name(NEW), "size": 3, "sha256": sha(b"abc"),
    });
    let edits: Vec<(&str, serde_json::Value)> = vec![
        ("v", 2.into()),
        ("product", "tsufiles".into()),
        ("platform", "android".into()),
        ("arch", "arm64".into()),
        ("asset", "lotus-share_26.12.1001_windows-x64.zip".into()),
        (
            "asset",
            "../../lotus-share_26.12.1001_windows-x64-setup.exe".into(),
        ),
        ("sha256", sha(b"abc").to_uppercase().into()),
        ("sha256", "abc".into()),
        ("size", 0.into()),
        ("size", (-1).into()),
        ("thua", "x".into()),
    ];
    for (k, val) in edits {
        let mut d = base.clone();
        d[k] = val.clone();
        let body = d.to_string().into_bytes();
        assert_eq!(
            verify_descriptor_with(&body, &sign(&body), &pinned(), T, NEW, CUR),
            Err(UpdateError::Mismatch),
            "{k}={val}"
        );
    }
    let mut d = base.clone();
    d.as_object_mut().unwrap().remove("sha256");
    let body = d.to_string().into_bytes();
    assert_eq!(
        verify_descriptor_with(&body, &sign(&body), &pinned(), T, NEW, CUR),
        Err(UpdateError::Mismatch)
    );
    // Đúng mô tả nhưng app hỏi cho đích khác.
    let body = base.to_string().into_bytes();
    assert_eq!(
        verify_descriptor_with(
            &body,
            &sign(&body),
            &pinned(),
            Target::WindowsArm64,
            NEW,
            CUR
        ),
        Err(UpdateError::Mismatch)
    );
    assert!(verify_descriptor_with(&body, &sign(&body), &pinned(), T, NEW, CUR).is_ok());
}

// Tệp trong thư mục đệm bị sửa sau khi tải ⇒ kiểm lại trước khi cài phát hiện.
#[test]
fn kiem_lai_truoc_khi_cai() {
    let dir = tmp();
    let pkg = b"bo cai".to_vec();
    let p = Package {
        version: NEW.into(),
        asset: T.asset_name(NEW),
        size: pkg.len() as u64,
        sha256: sha(&pkg),
    };
    let path = dir.join(&p.asset);
    std::fs::write(&path, &pkg).unwrap();
    assert!(open_verified(&path, &p).is_ok());
    std::fs::write(&path, b"bo cai la").unwrap();
    assert_eq!(
        open_verified(&path, &p).unwrap_err(),
        UpdateError::HashMismatch
    );
    std::fs::write(&path, b"bo caj").unwrap();
    assert_eq!(
        open_verified(&path, &p).unwrap_err(),
        UpdateError::HashMismatch
    );
}

// Windows: khi còn giữ handle đã kiểm, tiến trình khác không ghi/xoá được bộ cài.
#[cfg(windows)]
#[test]
fn giu_handle_chan_trao_tep() {
    let dir = tmp();
    let pkg = b"bo cai".to_vec();
    let p = Package {
        version: NEW.into(),
        asset: T.asset_name(NEW),
        size: pkg.len() as u64,
        sha256: sha(&pkg),
    };
    let path = dir.join(&p.asset);
    std::fs::write(&path, &pkg).unwrap();
    let held = open_verified(&path, &p).unwrap();
    assert!(std::fs::OpenOptions::new().write(true).open(&path).is_err());
    assert!(std::fs::remove_file(&path).is_err());
    drop(held);
    assert!(std::fs::remove_file(&path).is_ok());
}

#[test]
fn ham_cong_khai_chi_dung_khoa_ghim() {
    // Ký bằng khoá thử: bản công khai (khoá production) phải từ chối.
    let desc = descriptor(NEW, b"goi");
    assert_eq!(
        verify_descriptor(&desc, &sign(&desc), T, NEW, CUR),
        Err(UpdateError::BadSignature)
    );
}

#[test]
fn clean_chi_xoa_tep_cua_cap_nhat() {
    let dir = tmp();
    for f in [
        "lotus-share_26.12.1001_windows-x64-setup.exe",
        "lotus-share_26.12.1001_windows-x64-setup.exe.part",
        "lotus-share-cli_26.12.1001_linux-x64.part",
        "settings.json",
    ] {
        std::fs::write(dir.join(f), b"x").unwrap();
    }
    clean(&dir);
    assert_eq!(files(&dir), vec!["settings.json".to_owned()]);
}

#[test]
fn chuyen_huong_chi_trong_danh_sach() {
    let ok = |u: &str| redirect_allowed(&reqwest::Url::parse(u).unwrap());
    assert!(ok("https://release-assets.githubusercontent.com/a?b=c"));
    assert!(ok("https://github.com/tsumind-org/lotus-share/x"));
    for bad in [
        "http://github.com/x",
        "https://github.com:8443/x",
        "https://github.com.example.org/x",
        "https://github.com@example.org/x",
        "https://raw.githubusercontent.com/x",
        "https://127.0.0.1/x",
    ] {
        assert!(!ok(bad), "{bad}");
    }
}

#[test]
fn phien_ban_so_theo_so() {
    let v = |s| Version::parse(s).unwrap();
    assert!(v("26.12.1001") > v("26.11.1901"));
    assert!(
        v("26.10.0101") > v("26.9.3099"),
        "10 > 9 theo số, không theo chuỗi"
    );
    assert!(v("27.1.0101") > v("26.12.3199"));
    assert_eq!(v("26.09.0101"), v("26.9.0101"));
    for bad in [
        "26.12",
        "26.12.1001.1",
        "2.12.1001",
        "26.123.1001",
        "26.12.10011",
        "26.12.1o01",
        "٢٦.12.1001",
        " 26.12.1001",
    ] {
        assert!(Version::parse(bad).is_none(), "{bad}");
    }
}

#[test]
fn ten_tep_va_url() {
    assert_eq!(
        Target::from_parts("cli-linux", "arm64"),
        Some(Target::CliLinuxArm64)
    );
    assert_eq!(Target::from_parts("linux", "x64"), None);
    for t in Target::ALL {
        assert_eq!(Target::from_parts(t.platform(), t.arch()), Some(t));
    }
    let (d, s, a) = urls(RELEASE_BASE, Target::AndroidArmv7, NEW);
    let dir = "https://github.com/tsumind-org/lotus-share/releases/download/v26.12.1001";
    assert_eq!(
        d,
        format!("{dir}/lotus-share_26.12.1001_update-android-armv7.json")
    );
    assert_eq!(s, format!("{d}.sig"));
    assert_eq!(a, format!("{dir}/lotus-share_26.12.1001_android-armv7.apk"));
    assert_eq!(
        Target::CliWindowsArm64.descriptor_name(NEW),
        "lotus-share_26.12.1001_update-cli-windows-arm64.json"
    );
}

/// Tên gói phải đúng tên workflow phát hành đặt cho tệp Release - lệch là mọi bản cài báo "không khớp".
#[test]
fn ten_tep_khop_workflow_phat_hanh() {
    let wf = include_str!("../../../../.github/workflows/release-lotus.yml");
    let expect = [
        (
            Target::WindowsX64,
            r#"dist\lotus-share_$($env:V)_windows-x64-setup.exe"#,
        ),
        (
            Target::WindowsArm64,
            r#"dist\lotus-share_$($env:V)_windows-arm64-setup.exe"#,
        ),
        (
            Target::CliWindowsArm64,
            "lotus-share-cli_${{ needs.prepare.outputs.version }}_windows-arm64.exe",
        ),
    ];
    for (t, line) in expect {
        assert!(wf.contains(line), "workflow thiếu `{line}`");
        let shown = line
            .replace(r#"dist\"#, "")
            .replace("$($env:V)", NEW)
            .replace("${{ needs.prepare.outputs.version }}", NEW);
        assert_eq!(t.asset_name(NEW), shown);
    }
    // APK: tên gói đã ký do `tools/ky_apk.py` đặt; workflow giao cho nó các hậu tố arm64/armv7/x64.
    let ky_apk = include_str!("../../../../tools/ky_apk.py");
    assert!(wf.contains("tools/ky_apk.py ky --vao apk-chua-ky --ra dist"));
    assert!(ky_apk.contains("PRODUCT = \"lotus-share\""));
    assert!(ky_apk.contains("return f\"{PRODUCT}_{version}_android-{suffix}.apk\""));
    for (t, abi) in [
        (Target::AndroidArm64, "arm64"),
        (Target::AndroidArmv7, "armv7"),
        (Target::AndroidX64, "x64"),
    ] {
        assert!(wf.contains(&format!("-release:{abi}\"")), "{abi}");
        assert!(ky_apk.contains(&format!("\"{abi}\": ")), "{abi}");
        assert_eq!(
            t.asset_name(NEW),
            format!("lotus-share_{NEW}_android-{abi}.apk")
        );
    }
    // CLI ma trận: `lotus-share-cli_<V>_<out>` với out = linux-x64, windows-x64.exe, linux-arm64.
    assert!(
        wf.contains("dist/lotus-share-cli_${{ needs.prepare.outputs.version }}_${{ matrix.out }}")
    );
    for (t, out) in [
        (Target::CliLinuxX64, "linux-x64"),
        (Target::CliWindowsX64, "windows-x64.exe"),
        (Target::CliLinuxArm64, "linux-arm64"),
    ] {
        assert!(wf.contains(&format!("out: {out}\n")), "{out}");
        assert_eq!(t.asset_name(NEW), format!("lotus-share-cli_{NEW}_{out}"));
    }
}

/// Mẫu do `tools/ky_mo_ta_goi.py` ký bằng khoá thử `sk(7)` (test Python `test_trung_mau_lot_rust` giữ mẫu trùng byte):
/// công cụ ký của workflow phát hành và lõi kiểm của app nói cùng một định dạng.
#[test]
fn mau_tu_cong_cu_ky() {
    let body = include_bytes!("mau/lotus-share_26.12.1001_update-windows-x64.json");
    let sig = include_bytes!("mau/lotus-share_26.12.1001_update-windows-x64.json.sig");
    let p = verify_descriptor_with(body, sig, &pinned(), Target::WindowsX64, NEW, CUR).unwrap();
    let pkg = b"lotus-share mau thu\n";
    assert_eq!(p.asset, Target::WindowsX64.asset_name(NEW));
    assert_eq!(p.size, pkg.len() as u64);
    assert_eq!(p.sha256, sha(pkg));
    // Một chữ số `sha256` lệch (JSON vẫn hợp lệ) ⇒ chữ ký hỏng.
    let mut bad = body.to_vec();
    let i = bad.windows(10).position(|w| w == b"\"sha256\":\"").unwrap() + 10;
    bad[i] = if bad[i] == b'0' { b'1' } else { b'0' };
    assert!(matches!(
        verify_descriptor_with(&bad, sig, &pinned(), Target::WindowsX64, NEW, CUR),
        Err(UpdateError::BadSignature)
    ));
}

/// `data/updater/dich.json` (công cụ ký đọc) khớp từng đích của [`Target::ALL`]: thiếu/thừa/lệch tên ⇒ app không tìm thấy mô tả gói.
#[test]
fn dich_json_khop_target_all() {
    let v: serde_json::Value =
        serde_json::from_str(include_str!("../../../../data/updater/dich.json")).unwrap();
    let list = v["dich"].as_array().unwrap();
    assert_eq!(list.len(), Target::ALL.len());
    for (d, t) in list.iter().zip(Target::ALL) {
        assert_eq!(d["platform"], t.platform());
        assert_eq!(d["arch"], t.arch());
        assert_eq!(
            d["asset"].as_str().unwrap().replace("{v}", NEW),
            t.asset_name(NEW)
        );
    }
}
