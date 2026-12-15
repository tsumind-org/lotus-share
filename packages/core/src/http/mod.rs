use thiserror::Error;

pub mod client;
pub mod dto;
pub mod dto_v2;
pub mod server;
pub mod state;

/// lotus-share (KN-0059, `docs/adr/0005-rustls-aws-lc-rs-hau-luong-tu.md`): provider mật mã của kênh truyền tệp giữa thiết bị.
///
/// Ghim tường minh vào mọi `ClientConfig`/`ServerConfig`/bộ kiểm chứng thư của kênh này, KHÔNG dựa vào provider mặc định của
/// tiến trình: `ring` vẫn được biên dịch (webrtc/dtls kéo vào), nên dựa vào mặc định có thể lặng lẽ rơi về `ring` - không có
/// trao đổi khoá hậu lượng tử. Feature `prefer-post-quantum` đặt `X25519MLKEM768` lên đầu danh sách nhóm trao đổi khoá.
pub(crate) fn tls_provider() -> std::sync::Arc<rustls::crypto::CryptoProvider> {
    std::sync::Arc::new(rustls::crypto::aws_lc_rs::default_provider())
}

#[derive(Debug, Error)]
#[error("{status};{message:?}")]
pub struct StatusCodeError {
    pub status: u16,
    pub message: Option<String>,
}

#[cfg(test)]
mod tests {
    use rustls::NamedGroup;

    /// KN-0059: kênh truyền tệp dùng aws-lc-rs và ƯU TIÊN trao đổi khoá hậu lượng tử lai `X25519MLKEM768`; X25519 cổ điển vẫn
    /// có để nói chuyện với máy chưa hỗ trợ (TsuFiles, bản Lotus Share cũ - ClientHello gửi sẵn key share X25519 nên chọn được ngay).
    #[test]
    fn tls_provider_uu_tien_hau_luong_tu() {
        let provider = super::tls_provider();
        let groups: Vec<NamedGroup> = provider.kx_groups.iter().map(|g| g.name()).collect();
        assert_eq!(
            groups.first(),
            Some(&NamedGroup::X25519MLKEM768),
            "nhóm đầu: {groups:?}"
        );
        assert!(
            groups.contains(&NamedGroup::X25519),
            "thiếu X25519 cổ điển: {groups:?}"
        );
    }
}
