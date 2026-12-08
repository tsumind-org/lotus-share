//! Dữ liệu hỏng/ác ý từ thiết bị ngang hàng (NN1b, LANGUAGE_SELECTION.md 5.2 quy tắc 2): bộ phân tích phải trả lỗi,
//! không panic, không tràn ngăn xếp. Mẫu do fuzz (packages/core/fuzz) tìm ra cũng thêm vào đây.

use localsend::http::dto_v2::{PrepareUploadRequestDtoV2, RegisterDtoV2};
use localsend::model::discovery::MulticastMessageV2;
use localsend::util::filename::{is_valid, sanitize_path, Rules};

const GOI_HONG: &[&[u8]] = &[
    b"",
    b"{",
    b"null",
    b"[]",
    b"\xff\xfe\x00",
    br#"{"alias":"a"}"#,
    br#"{"alias":1,"version":"2.2","fingerprint":"f","port":53420,"protocol":"https"}"#,
    br#"{"alias":"a","version":"2.2","fingerprint":"f","port":70000,"protocol":"https"}"#,
    br#"{"alias":"a","version":"2.2","fingerprint":"f","port":-1,"protocol":"https"}"#,
    br#"{"alias":"a","version":"2.2","fingerprint":"f","port":53420,"protocol":"gopher"}"#,
    br#"{"alias":"a","version":"2.2","fingerprint":"f","port":53420,"protocol":"https","deviceType":7}"#,
    br#"{"alias":"\ud800","version":"2.2","fingerprint":"f","port":53420,"protocol":"https"}"#,
];

#[test]
fn goi_multicast_hong_bi_tu_choi() {
    for (i, goi) in GOI_HONG.iter().enumerate() {
        assert!(serde_json::from_slice::<MulticastMessageV2>(goi).is_err(), "mẫu #{i} phải bị từ chối");
        assert!(serde_json::from_slice::<RegisterDtoV2>(goi).is_err(), "mẫu #{i} (register) phải bị từ chối");
    }
}

#[test]
fn json_long_sau_khong_tran_ngan_xep() {
    // serde_json giới hạn độ sâu 128; mảng lồng 100k tầng phải ra lỗi chứ không làm sập tiến trình.
    let sau = 100_000;
    let mut goi = Vec::with_capacity(sau * 2);
    goi.extend(std::iter::repeat_n(b'[', sau));
    goi.extend(std::iter::repeat_n(b']', sau));
    assert!(serde_json::from_slice::<MulticastMessageV2>(&goi).is_err());
    assert!(serde_json::from_slice::<PrepareUploadRequestDtoV2>(&goi).is_err());
    assert!(serde_json::from_slice::<serde_json::Value>(&goi).is_err());
}

#[test]
fn prepare_upload_hong_bi_tu_choi() {
    for goi in [
        &br#"{"info":{"alias":"a"},"files":{}}"#[..],
        br#"{"files":{"x":{"id":"x","fileName":"a","size":-5,"fileType":"text/plain"}}}"#,
        br#"{"files":[1,2,3]}"#,
    ] {
        assert!(serde_json::from_slice::<PrepareUploadRequestDtoV2>(goi).is_err(), "{}", String::from_utf8_lossy(goi));
    }
}

#[test]
fn ten_tep_ac_y_bi_thu_gon() {
    let mau = [
        "../../etc/passwd",
        "..\\..\\Windows\\System32\\drivers\\etc\\hosts",
        "/",
        "..",
        ".",
        "a/../..",
        "CON",
        "con.txt",
        "aux.tar.gz",
        "ten\0an.exe",
        "cham-cuoi. ",
        "C:\\tep.txt",
        "\u{202e}gpj.exe",
        &"x".repeat(1000),
        &"ệ".repeat(200),
    ];
    for duong_dan in mau {
        for quy_tac in [Rules::Windows, Rules::Hfs, Rules::Fat, Rules::Posix, Rules::Universal] {
            let ten = sanitize_path(duong_dan, quy_tac);
            assert!(!ten.contains(['/', '\\', '\0']), "{duong_dan:?} -> {ten:?}");
            assert!(ten != "." && ten != "..", "{duong_dan:?} -> {ten:?}");
            assert!(ten.len() <= 255, "{duong_dan:?} -> {} byte", ten.len());
            assert!(ten.is_empty() || is_valid(&ten, quy_tac), "{quy_tac:?}: {duong_dan:?} -> {ten:?}");
        }
    }
}
