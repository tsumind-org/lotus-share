# Sổ báo nhầm antivirus - Lotus Share

Chuẩn: `.standards/docs/DISTRIBUTION_TRUST.md` mục 3 và 3.1 (nộp trong 48 giờ kể từ khi phát hiện; Release giữ ở nháp tới khi
gỡ cờ hoặc chủ dự án chấp nhận). Lần trước: `logs/handover/20261118-02_bao-nham-virustotal-26111801.md`.

## 0. Bản 26.12.2701 (quét 27/12/2026; phát hành 30/12/2026, chủ dự án chấp nhận cờ APEX 1/74)

| Tệp | SHA-256 | Engine (nhãn) |
| --- | --- | --- |
| `lotus-share_26.12.2701_windows-x64-setup.exe` | `273f4c20729bc6f99d611213f5599e547af5d6abf32dec43bb54396c743411ed` | APEX (`Malicious`) - 1/74 |

21 tệp còn lại: 0 cờ, đọc lại từng tệp ngày 30/12/2026 (run 52642823823). VirusTotal phân tích 21 tệp này lúc 01:00-01:56 ngày 27/12/2026 và bộ cài x64 lúc 01:38
ngày 30/12/2026 (giờ Việt Nam). Lần quét lúc phát hành dùng workflow cũ có thể ghi nhầm tệp có cờ là sạch (phiếu HD-0322) nên chỉ dùng kết quả đọc lại này.

DeepInstinct và Cylance, từng gắn cờ bộ cài 26.12.2502, không gắn cờ bản này. Nhãn của APEX là nhãn chung, không tên họ mã độc: nhiều khả
năng là báo nhầm. Đã nộp cho SecureAge ngày 30/12/2026.

| Engine | Tệp | Ngày nộp | Mã hồ sơ | Ngày gỡ |
| --- | --- | --- | --- | --- |
| SecureAge (APEX) | bộ cài Windows x64 | 30/12/2026 | trang báo đã nhận, không cấp mã | |

Đo lại từ ngày 02/01/2027 bằng workflow **Đo lại VirusTotal** (`virustotal-do-lai.yml`, nhập 1-40 SHA-256; chỉ nhập một mã khi cần phân tích lại): hãng gỡ thì ghi ngày, chưa gỡ thì nộp lại.

Phân tích lại ngày 30/12/2026 (giờ Việt Nam, trong ngày nộp): bộ cài 26.12.2701 còn 1 cờ APEX (run 52586904988); bộ cài 26.12.2502 còn 2 cờ, APEX đã gỡ (run 52586897769).

## 1. Bản 26.12.2502 (quét và đọc tên engine 25/12/2026)

| Tệp | SHA-256 | Engine (nhãn) |
| --- | --- | --- |
| `lotus-share_26.12.2502_windows-x64-setup.exe` | `32bbd74080ee9af6cf0ef484220bfe1ea715da76a68eee9ec6b6f8b8c04b9e64` | APEX (`Malicious`), DeepInstinct (`MALICIOUS`), Cylance (`Unsafe`) - 3/74 |

21 tệp còn lại trong bảng quét: 0 cờ, gồm cả hai tệp Linux ARM64 mà Microsoft gắn cờ ở 26.12.2501. Microsoft, Kaspersky, ESET, BitDefender không gắn cờ
bộ cài. Bản `.zip` Windows chứa cùng ứng dụng: 0 cờ.

Đánh giá: nhiều khả năng là báo nhầm. Cả ba chỉ trả nhãn chung, không tên họ mã độc, và đúng ba engine này đã gắn cờ bộ cài x64 của 26.11.1801
(`logs/handover/20261118-02_bao-nham-virustotal-26111801.md`).

### Theo dõi

| Engine | Tệp | Ngày nộp | Mã hồ sơ | Ngày gỡ |
| --- | --- | --- | --- | --- |
| SecureAge (APEX) | bộ cài Windows x64 | 25/12/2026 | trang báo đã nhận, không cấp mã | đã gỡ, đo 30/12/2026 |
| Deep Instinct | bộ cài Windows x64 | 25/12/2026 | email, không có mã | chưa gỡ (đo 30/12/2026) |
| Arctic Wolf (Cylance) | bộ cài Windows x64 | 25/12/2026 | email, không có mã | chưa gỡ (đo 30/12/2026) |

## 1b. Bản 26.12.2501 (KHÔNG phát hành, KHÔNG nộp; giữ để đối chiếu)

| Tệp | SHA-256 | Engine (nhãn) |
| --- | --- | --- |
| `lotus-share-cli_26.12.2501_linux-arm64` | `4d3a62e9f61f9644433250e523fa6340e47e3395afbb9d18746528ee3a6fefb9` | Microsoft (`Trojan:Script/Wacatac.B!ml`) - 1/74 |
| `lotus-share-26.12.2501-linux-arm-64.AppImage` | `8585db8d13dcfcc28bff744d0744819a305781c672b99014e70224c02d53f6c9` | Microsoft (`Trojan:Script/Wacatac.C!ml`) - 1/74 |
| `lotus-share_26.12.2501_windows-x64-setup.exe` | `ada1fdbe6f46f5f4c2a689fbf79d9229dcd1a3f3117d57eba7396992bb7b1d0d` | APEX (`Malicious`), Cylance (`Unsafe`) - 2/74 |

19 tệp còn lại trong bảng quét: 0 cờ. Kaspersky, ESET, BitDefender không gắn cờ tệp nào trong ba tệp trên; Microsoft không
gắn cờ bộ cài Windows.

Đánh giá: nhiều khả năng là báo nhầm. Đuôi `!ml` là nhãn học máy của Microsoft; APEX và Cylance cũng trả nhãn chung, không tên
họ mã độc, và đã gắn cờ bộ cài x64 của 26.11.1901 theo cùng kiểu. Bản Linux x64 dựng từ cùng mã nguồn không bị gắn cờ. Điểm mới so với
các lần trước là Microsoft gắn cờ tệp Linux ARM64, nên cần nộp cho Microsoft.

## 2. Nơi nộp (chỉ gửi cho hãng đang gắn cờ)

- Microsoft: <https://www.microsoft.com/en-us/wdsi/filesubmission>, chọn **Software developer**, mỗi tệp một lượt, chọn báo nhầm
  ("incorrectly detected").
- SecureAge (APEX): <https://uav.secureage.com/falsepositive/index.php>, không cần tài khoản, mỗi lượt một tệp tối đa 30 MB. Mô tả không dùng dấu nháy (trang ghép
  thẳng chuỗi vào HTML). Agent nộp được bằng Chromium khi chủ dự án đã đồng ý gửi.
- Deep Instinct: email `vt-fps-requests@deepinstinct.com`.
- Arctic Wolf (Cylance): email `virustotal@arcticwolf.com`.

Khi Release còn ở nháp, hãng không mở được link tải: đính kèm chính tệp đó. Gmail chặn đính kèm `.exe`, nên hãng chỉ nhận thư thì nộp sau khi Publish.

## 3. Nội dung nộp (tiếng Anh, thay phần trong ngoặc nhọn theo bảng mục 1)

> Product: Lotus Share 26.12.2502 (open source, Apache-2.0), a local network file sharing app by TsuMIND.
> File: {file name}. SHA-256: {hash}. Detection: {engine and label}.
> Report: `https://www.virustotal.com/gui/file/{hash}`
>
> We believe this is a false positive from a machine learning model on a new binary without an Authenticode signature. The
> file is built by GitHub Actions from tag v26.12.2502 (commit d4045ba3b10c2c008027253839d07b42d1ea5245) of
> <https://github.com/tsumind-org/lotus-share>. The release includes an SBOM, Sigstore-signed checksums and SLSA build provenance.
>
> Behaviour: transfers files that the user selects between devices on the local network over TLS (port 53420), with device
> discovery by multicast on the same port. The only internet access is the product update check and signed update download
> (lotus.tsumind.com, tsumind.com, GitHub Releases). No accounts, no telemetry. No packer or obfuscator is used.
>
> Privacy: <https://lotus.tsumind.com/privacy/>. Security contact:
> <https://github.com/tsumind-org/lotus-share/blob/main/SECURITY.md>. Please review the file and remove the detection.
