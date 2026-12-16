use crate::http::server::common::error::AppError;
use bytes::Bytes;
use http_body_util::{BodyExt, LengthLimitError, Limited};
use hyper::body::Incoming;
use hyper::StatusCode;
use serde::de::DeserializeOwned;

/// Bodies holding one device description or nonce.
pub(crate) const SMALL_BODY_LIMIT: usize = 64 * 1024;

/// Bodies holding a file list (about 200 bytes per file, plus message text).
pub(crate) const FILE_LIST_BODY_LIMIT: usize = 16 * 1024 * 1024;

/// Reads the body, refusing more than `limit` bytes so that a peer cannot
/// exhaust memory (GHSA-8873-jx33-49rq).
pub(crate) async fn collect_limited(body: Incoming, limit: usize) -> Result<Bytes, AppError> {
    match Limited::new(body, limit).collect().await {
        Ok(collected) => Ok(collected.to_bytes()),
        Err(err) if err.is::<LengthLimitError>() => {
            Err(AppError::Status(StatusCode::PAYLOAD_TOO_LARGE))
        }
        Err(err) => {
            tracing::warn!("Failed to read the request body: {err:#}");
            Err(AppError::BadRequest("Invalid request body".to_string()))
        }
    }
}

pub(crate) trait CollectToJson {
    async fn collect_to_json<T: DeserializeOwned>(self, limit: usize) -> Result<T, AppError>;
}

impl CollectToJson for Incoming {
    async fn collect_to_json<T: DeserializeOwned>(self, limit: usize) -> Result<T, AppError> {
        let bytes = collect_limited(self, limit).await?;
        serde_json::from_slice::<T>(&bytes).map_err(|err| {
            tracing::warn!("Failed to parse JSON body: {err:#}");
            AppError::BadRequest("Invalid JSON body".to_string())
        })
    }
}
