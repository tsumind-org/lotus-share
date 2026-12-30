import UIKit
import UniformTypeIdentifiers
import share_handler_ios_models

/// Nhận mục từ bảng Chia sẻ, chép vào thư mục nhóm rồi mở Lotus Share.
///
/// Thay `ShareHandlerIosViewController` của thư viện: lớp đó đóng phần mở rộng khi còn đang chép, gửi đường dẫn đã mã hoá phần trăm
/// (tên có dấu cách hay tiếng Việt thì app không mở được) và sập khi thiếu nhóm ứng dụng. Dữ liệu ghi ra giữ nguyên khuôn thư viện đọc.
class ShareViewController: UIViewController {
  private let khoa = "ShareKey"
  private var daChay = false

  /// `com.x.ShareExtension` => `com.x`
  private lazy var maApp: String = ((Bundle.main.bundleIdentifier ?? "") as NSString).deletingPathExtension

  override func viewDidLoad() {
    super.viewDidLoad()
    dungGiaoDien()
  }

  /// Chỉ làm việc khi đã hiện trên màn hình: sớm hơn thì hộp báo lỗi không hiện được và chuỗi responder chưa nối tới ứng dụng.
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !daChay else { return }
    daChay = true
    Task { await xuLy() }
  }

  private func dungGiaoDien() {
    let quay = UIActivityIndicatorView(style: .medium)
    quay.startAnimating()
    let nhan = UILabel()
    nhan.text = "Đang chuẩn bị tệp…"
    nhan.font = .preferredFont(forTextStyle: .body)
    nhan.adjustsFontForContentSizeCategory = true
    nhan.numberOfLines = 0
    let hang = UIStackView(arrangedSubviews: [quay, nhan])
    hang.spacing = 12
    hang.alignment = .center
    hang.isLayoutMarginsRelativeArrangement = true
    hang.layoutMargins = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
    hang.backgroundColor = .secondarySystemBackground
    hang.layer.cornerRadius = 14
    hang.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(hang)
    NSLayoutConstraint.activate([
      hang.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      hang.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      hang.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40),
    ])
  }

  private func xuLy() async {
    // Bản tự ký có thể bị công cụ ký đổi hoặc bỏ nhóm ứng dụng.
    let nhom = "group.\(maApp)"
    guard let goc = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: nhom),
      let kho = UserDefaults(suiteName: nhom),
      let thuMuc = try? ThuMucChiaSe(trong: goc)
    else {
      await baoLoi("Bản cài này không dùng được nút Chia sẻ. Hãy mở Lotus Share rồi chọn tệp trong ứng dụng.")
      return ketThuc()
    }

    var tep: [SharedAttachment] = []
    var chu: [String] = []
    var hong = 0
    let muc = (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }.flatMap { $0.attachments ?? [] }
    for m in muc {
      do {
        if m.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
          tep.append(try await chepTuTep(m, vao: thuMuc))
        } else if let loai = [UTType.image, .movie, .audio].first(where: { m.hasItemConformingToTypeIdentifier($0.identifier) }) {
          tep.append(try await chepNoiDung(m, loai: loai, vao: thuMuc))
        } else if m.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
          chu.append(try await docChu(m, loai: .url))
        } else if m.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
          chu.append(try await docChu(m, loai: .text))
        } else {
          tep.append(try await chepNoiDung(m, loai: .data, vao: thuMuc))
        }
      } catch {
        NSLog("Lotus Share: không đọc được một mục chia sẻ: %@", "\(error)")
        hong += 1
      }
    }

    if hong > 0 {
      await baoLoi(hong == muc.count ? "Không đọc được nội dung được chia sẻ." : "Không đọc được \(hong) trong \(muc.count) mục.")
    }
    if tep.isEmpty && chu.isEmpty {
      thuMuc.xoa()
      return ketThuc()
    }

    let goi = SharedMedia(
      attachments: tep, conversationIdentifier: nil, content: chu.joined(separator: "\n"), speakableGroupName: nil,
      serviceName: nil, senderIdentifier: nil, imageFilePath: nil)
    kho.set(goi.toJson(), forKey: khoa)
    // Không trả lời kịp thì app có thể đang mở và đã đọc tệp: giữ nguyên, app tự dọn sau.
    if await moApp() == .tuChoi {
      kho.removeObject(forKey: khoa)
      thuMuc.xoa()
      await baoLoi("Không mở được Lotus Share. Hãy mở ứng dụng rồi chọn tệp trong đó.")
    }
    ketThuc()
  }

  // MARK: - Đọc từng mục

  private func chepTuTep(_ m: NSItemProvider, vao thuMuc: ThuMucChiaSe) async throws -> SharedAttachment {
    let du = try await m.loadItem(forTypeIdentifier: UTType.fileURL.identifier)
    guard let nguon = (du as? URL) ?? (du as? Data).flatMap({ URL(dataRepresentation: $0, relativeTo: nil) }) else {
      throw LoiChiaSe.khongCoDuLieu
    }
    // Chép ở luồng nền để tệp lớn không làm đứng giao diện.
    return try await Task.detached {
      let mo = nguon.startAccessingSecurityScopedResource()
      defer { if mo { nguon.stopAccessingSecurityScopedResource() } }
      return try thuMuc.chep(nguon, loai: .file)
    }.value
  }

  private func chepNoiDung(_ m: NSItemProvider, loai: UTType, vao thuMuc: ThuMucChiaSe) async throws -> SharedAttachment {
    let kieu: SharedAttachmentType = loai == .image ? .image : loai == .movie ? .video : loai == .audio ? .audio : .file
    do {
      return try await withCheckedThrowingContinuation { tiep in
        // Tệp tạm bị xoá ngay khi khối này kết thúc nên phải chép ở đây.
        _ = m.loadFileRepresentation(forTypeIdentifier: loai.identifier) { url, loi in
          guard let url = url else { return tiep.resume(throwing: loi ?? LoiChiaSe.khongCoDuLieu) }
          tiep.resume(with: Result { try thuMuc.chep(url, loai: kieu) })
        }
      }
    } catch where loai == .image {
      // Ảnh chụp màn hình vừa chụp có khi chỉ nằm trong bộ nhớ.
      let du = try await m.loadItem(forTypeIdentifier: loai.identifier)
      guard let anh = (du as? UIImage)?.pngData() ?? (du as? Data) else { throw LoiChiaSe.khongCoDuLieu }
      return try thuMuc.ghi(anh, ten: "Anh-\(Int(Date().timeIntervalSince1970)).png", loai: .image)
    }
  }

  private func docChu(_ m: NSItemProvider, loai: UTType) async throws -> String {
    let du = try await m.loadItem(forTypeIdentifier: loai.identifier)
    if let s = du as? String { return s }
    if let u = du as? URL { return u.isFileURL ? try String(contentsOf: u, encoding: .utf8) : u.absoluteString }
    if let d = du as? Data, let s = String(data: d, encoding: .utf8) { return s }
    throw LoiChiaSe.khongCoDuLieu
  }

  // MARK: - Mở app, báo lỗi

  /// Phần mở rộng không được gọi `UIApplication.shared`, nên tìm đối tượng đó qua chuỗi responder.
  @MainActor private func moApp() async -> KetQuaMo {
    guard let url = URL(string: "ShareMedia-\(maApp)://\(maApp)?key=\(khoa)") else { return .tuChoi }
    var r: UIResponder? = self
    while let hienTai = r, !(hienTai is UIApplication) { r = hienTai.next }
    let lenh = NSSelectorFromString("openURL:options:completionHandler:")
    guard let app = r, app.responds(to: lenh), let ham = app.method(for: lenh) else { return .tuChoi }
    typealias Mo = @convention(c) (NSObject, Selector, NSURL, NSDictionary, @escaping @convention(block) (Bool) -> Void) -> Void
    return await withCheckedContinuation { tiep in
      // Hạn 5 giây để phần mở rộng không treo khi iOS không trả lời.
      var daXong = false
      let xong: (KetQuaMo) -> Void = { ketQua in
        DispatchQueue.main.async {
          guard !daXong else { return }
          daXong = true
          tiep.resume(returning: ketQua)
        }
      }
      unsafeBitCast(ham, to: Mo.self)(app, lenh, url as NSURL, NSDictionary()) { xong($0 ? .duoc : .tuChoi) }
      DispatchQueue.main.asyncAfter(deadline: .now() + 5) { xong(.khongTraLoi) }
    }
  }

  @MainActor private func baoLoi(_ loi: String) async {
    // UIKit lặng lẽ bỏ qua hộp thoại khi màn không còn hiện; chờ nó thì treo mãi.
    guard view.window != nil, presentedViewController == nil else { return }
    await withCheckedContinuation { (tiep: CheckedContinuation<Void, Never>) in
      let hop = UIAlertController(title: "Lotus Share", message: loi, preferredStyle: .alert)
      hop.addAction(UIAlertAction(title: "Đóng", style: .default) { _ in tiep.resume() })
      present(hop, animated: true)
    }
  }

  @MainActor private func ketThuc() {
    extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
  }
}

private enum KetQuaMo { case duoc, tuChoi, khongTraLoi }

private enum LoiChiaSe: Error { case khongCoDuLieu, khongPhaiTep }

/// `chia-se/<UUID>` trong thư mục nhóm. Mỗi lần chia sẻ một thư mục nên trùng tên không đè tệp đang chờ gửi, và tên tệp không đụng
/// thư mục hệ thống như `Library`. App xoá các thư mục cũ khi dọn bộ nhớ đệm (`cache_helper.dart`).
///
/// `@unchecked Sendable`: các mục được chép lần lượt, không bao giờ hai mục cùng lúc.
private final class ThuMucChiaSe: @unchecked Sendable {
  private let url: URL
  private var tenDaDung = Set<String>()

  init(trong goc: URL) throws {
    url = goc.appendingPathComponent("chia-se").appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  func chep(_ nguon: URL, loai: SharedAttachmentType) throws -> SharedAttachment {
    // App chỉ gửi được tệp thường; thư mục và gói kiểu .pages tính là mục hỏng.
    var laThuMuc: ObjCBool = false
    guard FileManager.default.fileExists(atPath: nguon.path, isDirectory: &laThuMuc), !laThuMuc.boolValue else {
      throw LoiChiaSe.khongPhaiTep
    }
    let dich = try dichCho(nguon.lastPathComponent)
    try FileManager.default.copyItem(at: nguon, to: dich)
    return ketQua(dich, loai)
  }

  func ghi(_ du: Data, ten: String, loai: SharedAttachmentType) throws -> SharedAttachment {
    let dich = try dichCho(ten)
    try du.write(to: dich, options: .atomic)
    return ketQua(dich, loai)
  }

  func xoa() {
    try? FileManager.default.removeItem(at: url)
  }

  /// Phía app chỉ bỏ "file://", không giải mã phần trăm.
  private func ketQua(_ dich: URL, _ loai: SharedAttachmentType) -> SharedAttachment {
    SharedAttachment(path: "file://" + dich.path, type: loai)
  }

  private func dichCho(_ ten: String) throws -> URL {
    guard !ten.isEmpty, ten != ".", ten != "..", !ten.contains("/") else { throw LoiChiaSe.khongPhaiTep }
    let goc = (ten as NSString).deletingPathExtension
    let duoi = (ten as NSString).pathExtension
    var ra = ten
    var so = 2
    while !tenDaDung.insert(ra.lowercased()).inserted {
      ra = duoi.isEmpty ? "\(goc)_\(so)" : "\(goc)_\(so).\(duoi)"
      so += 1
    }
    return url.appendingPathComponent(ra)
  }
}
