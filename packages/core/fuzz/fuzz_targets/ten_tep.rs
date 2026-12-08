//! Tên tệp/đường dẫn do bên gửi khai (`fileName` ở `prepare-upload`) qua `util::filename::sanitize_path` - đường nhận của CLI
//! (`cli/src/util.rs`). Ứng dụng Flutter tự làm sạch tên phía Dart (`receive_controller.dart`), phần đó không nằm trong đích này.
//! Bất biến: kết quả không chứa dấu phân cách, không phải `.`/`..`, không quá 255 byte, và hợp lệ theo
//! đúng bộ quy tắc hệ tệp đã chọn (hoặc rỗng - bên gọi thay bằng tên mặc định).
#![no_main]

use libfuzzer_sys::fuzz_target;
use localsend::util::filename::{is_valid, sanitize_path, Rules};

const QUY_TAC: [Rules; 5] = [Rules::Windows, Rules::Hfs, Rules::Fat, Rules::Posix, Rules::Universal];

fuzz_target!(|duong_dan: &str| {
    for quy_tac in QUY_TAC {
        let ten = sanitize_path(duong_dan, quy_tac);
        assert!(!ten.contains('/') && !ten.contains('\\') && !ten.contains('\0'), "{ten:?}");
        assert!(ten != "." && ten != "..", "{ten:?}");
        assert!(ten.len() <= 255, "{} byte", ten.len());
        assert!(ten.is_empty() || is_valid(&ten, quy_tac), "{quy_tac:?}: {ten:?}");
    }
});
