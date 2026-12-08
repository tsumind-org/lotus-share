//! Gói chào UDP multicast (cổng 53420) - bất kỳ máy nào trong mạng gửi được.
//! Bất biến: phân tích không panic; gói hợp lệ tuần tự hoá lại được và đọc lại ra cùng nội dung.
#![no_main]

use libfuzzer_sys::fuzz_target;
use localsend::model::discovery::MulticastMessageV2;

fuzz_target!(|du_lieu: &[u8]| {
    if let Ok(goi) = serde_json::from_slice::<MulticastMessageV2>(du_lieu) {
        let lai = serde_json::to_vec(&goi).expect("gói đã đọc phải tuần tự hoá lại được");
        let goi2: MulticastMessageV2 = serde_json::from_slice(&lai).expect("đọc lại gói vừa ghi");
        assert_eq!(serde_json::to_vec(&goi2).unwrap(), lai);
    }
});
