import UIKit
import UniformTypeIdentifiers
import share_handler_ios_models

/// Nhận mục từ bảng Chia sẻ, chép vào thư mục nhóm rồi mở Lotus Share.
///
/// Thay `ShareHandlerIosViewController` của thư viện: lớp đó đóng phần mở rộng khi còn đang chép, gửi đường dẫn đã mã hoá phần trăm
/// (tên có dấu cách hay tiếng Việt thì app không mở được) và sập khi thiếu nhóm ứng dụng. Dữ liệu ghi ra giữ nguyên khuôn thư viện đọc.
class ShareViewController: UIViewController {
  private let khoa = "ShareKey"
  private var tenDaDung = Set<String>()

  /// `com.x.ShareExtension` => `com.x`
  private lazy var maApp: String = ((Bundle.main.bundleIdentifier ?? "") as NSString).deletingPathExtension

  override func viewDidLoad() {
    super.viewDidLoad()
    dungGiaoDien()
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
    guard let thuMuc = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: nhom),
      let kho = UserDefaults(suiteName: nhom)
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
      return ketThuc()
    }

    let goi = SharedMedia(
      attachments: tep, conversationIdentifier: nil, content: chu.joined(separator: "\n"), speakableGroupName: nil,
      serviceName: nil, senderIdentifier: nil, imageFilePath: nil)
    kho.set(goi.toJson(), forKey: khoa)
    if !(await moApp()) {
      await baoLoi("Không mở được Lotus Share. Hãy mở ứng dụng rồi chọn tệp trong đó.")
    }
    ketThuc()
  }

  // MARK: - Đọc từng mục

  private enum Loi: Error { case khongCoDuLieu }

  private func chepTuTep(_ m: NSItemProvider, vao thuMuc: URL) async throws -> SharedAttachment {
    let du = try await m.loadItem(forTypeIdentifier: UTType.fileURL.identifier)
    guard let nguon = (du as? URL) ?? (du as? Data).flatMap({ URL(dataRepresentation: $0, relativeTo: nil) }) else {
      throw Loi.khongCoDuLieu
    }
    let mo = nguon.startAccessingSecurityScopedResource()
    defer { if mo { nguon.stopAccessingSecurityScopedResource() } }
    return try chep(nguon, vao: thuMuc, loai: .file)
  }

  private func chepNoiDung(_ m: NSItemProvider, loai: UTType, vao thuMuc: URL) async throws -> SharedAttachment {
    let kieu: SharedAttachmentType = loai == .image ? .image : loai == .movie ? .video : loai == .audio ? .audio : .file
    do {
      return try await withCheckedThrowingContinuation { tiep in
        // Tệp tạm bị xoá ngay khi khối này kết thúc nên phải chép ở đây.
        _ = m.loadFileRepresentation(forTypeIdentifier: loai.identifier) { url, loi in
          guard let url = url else { return tiep.resume(throwing: loi ?? Loi.khongCoDuLieu) }
          tiep.resume(with: Result { try self.chep(url, vao: thuMuc, loai: kieu) })
        }
      }
    } catch where loai == .image {
      // Ảnh chụp màn hình vừa chụp có khi chỉ nằm trong bộ nhớ.
      let du = try await m.loadItem(forTypeIdentifier: loai.identifier)
      guard let anh = (du as? UIImage)?.pngData() ?? (du as? Data) else { throw Loi.khongCoDuLieu }
      let dich = thuMuc.appendingPathComponent(tenKhongTrung("Anh-\(Int(Date().timeIntervalSince1970)).png"))
      try anh.write(to: dich, options: .atomic)
      return SharedAttachment(path: "file://" + dich.path, type: .image)
    }
  }

  private func docChu(_ m: NSItemProvider, loai: UTType) async throws -> String {
    let du = try await m.loadItem(forTypeIdentifier: loai.identifier)
    if let s = du as? String { return s }
    if let u = du as? URL { return u.isFileURL ? try String(contentsOf: u, encoding: .utf8) : u.absoluteString }
    if let d = du as? Data, let s = String(data: d, encoding: .utf8) { return s }
    throw Loi.khongCoDuLieu
  }

  private func chep(_ nguon: URL, vao thuMuc: URL, loai: SharedAttachmentType) throws -> SharedAttachment {
    let dich = thuMuc.appendingPathComponent(tenKhongTrung(nguon.lastPathComponent))
    try? FileManager.default.removeItem(at: dich)
    try FileManager.default.copyItem(at: nguon, to: dich)
    // Phía app chỉ bỏ "file://", không giải mã phần trăm.
    return SharedAttachment(path: "file://" + dich.path, type: loai)
  }

  private func tenKhongTrung(_ ten: String) -> String {
    let goc = (ten as NSString).deletingPathExtension
    let duoi = (ten as NSString).pathExtension
    var ra = ten
    var so = 2
    while !tenDaDung.insert(ra.lowercased()).inserted {
      ra = duoi.isEmpty ? "\(goc)_\(so)" : "\(goc)_\(so).\(duoi)"
      so += 1
    }
    return ra
  }

  // MARK: - Mở app, báo lỗi

  /// Phần mở rộng không được gọi `UIApplication.shared`, nên tìm đối tượng đó qua chuỗi responder.
  @MainActor private func moApp() async -> Bool {
    guard let url = URL(string: "ShareMedia-\(maApp)://\(maApp)?key=\(khoa)") else { return false }
    var r: UIResponder? = self
    while let hienTai = r, !(hienTai is UIApplication) { r = hienTai.next }
    let lenh = NSSelectorFromString("openURL:options:completionHandler:")
    guard let app = r, app.responds(to: lenh), let ham = app.method(for: lenh) else { return false }
    typealias Mo = @convention(c) (NSObject, Selector, NSURL, NSDictionary, @escaping @convention(block) (Bool) -> Void) -> Void
    return await withCheckedContinuation { tiep in
      unsafeBitCast(ham, to: Mo.self)(app, lenh, url as NSURL, NSDictionary()) { tiep.resume(returning: $0) }
    }
  }

  @MainActor private func baoLoi(_ loi: String) async {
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
