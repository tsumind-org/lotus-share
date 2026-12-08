//! Thân yêu cầu/phản hồi JSON của `/api/lotus/v2/` từ thiết bị ngang hàng (máy chủ đọc `register`,
//! `prepare-upload`; client đọc phản hồi `register`, `info`, `prepare-upload`, `prepare-download`).
//! Byte đầu chọn DTO; bất biến: không panic, DTO hợp lệ tuần tự hoá lại được.
#![no_main]

use libfuzzer_sys::fuzz_target;
use localsend::http::dto_v2::{
    InfoResponseDtoV2, PrepareDownloadResponseDtoV2, PrepareUploadRequestDtoV2,
    PrepareUploadResponseDtoV2, RegisterDtoV2, RegisterResponseDtoV2,
};
use serde::{de::DeserializeOwned, Serialize};

fn thu<T: DeserializeOwned + Serialize>(du_lieu: &[u8]) {
    if let Ok(dto) = serde_json::from_slice::<T>(du_lieu) {
        let lai = serde_json::to_vec(&dto).expect("DTO đã đọc phải tuần tự hoá lại được");
        let _: T = serde_json::from_slice(&lai).expect("đọc lại DTO vừa ghi");
    }
}

fuzz_target!(|du_lieu: &[u8]| {
    let Some((&chon, than)) = du_lieu.split_first() else { return };
    match chon % 6 {
        0 => thu::<RegisterDtoV2>(than),
        1 => thu::<RegisterResponseDtoV2>(than),
        2 => thu::<PrepareUploadRequestDtoV2>(than),
        3 => thu::<PrepareUploadResponseDtoV2>(than),
        4 => thu::<InfoResponseDtoV2>(than),
        _ => thu::<PrepareDownloadResponseDtoV2>(than),
    }
});
