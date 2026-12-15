//! Lõi Lotus Share. `unsafe` bị cấm toàn crate; ngoại lệ duy nhất là `util::android_fd` (FFI Android SAF).
#![deny(unsafe_code)]

#[cfg(feature = "crypto")]
pub mod crypto;
#[cfg(feature = "discovery")]
pub mod discovery;
#[cfg(feature = "http")]
pub mod http;
pub mod model;
#[cfg(feature = "multicast")]
pub mod multicast;
#[cfg(feature = "update")]
pub mod update;
pub mod util;
pub mod webrtc;

/// lotus-share (ADR-0005): đặt `aws-lc-rs` làm provider mặc định của tiến trình. `ring` cũng được biên dịch (webrtc/dtls kéo vào)
/// nên rustls KHÔNG tự chọn được provider: mọi `ClientConfig::builder()` của thư viện khác (tokio-tungstenite, dtls) gọi trước khi có
/// provider mặc định sẽ panic. Gọi ở mọi lối vào dựng TLS không qua `http::tls_provider()`; gọi lại nhiều lần vô hại.
#[cfg(any(feature = "http", feature = "update", feature = "webrtc-signaling"))]
pub fn cai_tls_provider_mac_dinh() {
    let _ = rustls::crypto::aws_lc_rs::default_provider().install_default();
}

#[cfg(feature = "http")]
pub use reqwest;
pub use serde_json;
