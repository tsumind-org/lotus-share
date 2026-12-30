///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsVi extends Translations with BaseTranslations<AppLocale, Translations> {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  TranslationsVi({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<AppLocale, Translations>? meta,
  }) : assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
       _meta =
           meta ??
           TranslationMetadata(
             locale: AppLocale.vi,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ),
       super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

  /// Metadata for the translations of <vi>.
  final TranslationMetadata<AppLocale, Translations> _meta;
  @override
  TranslationMetadata<AppLocale, Translations> get $meta => _meta;

  late final TranslationsVi _root = this; // ignore: unused_field

  @override
  TranslationsVi $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsVi(meta: meta ?? this.$meta);

  // Translations
  @override
  String get appName => 'Lotus Share';
  @override
  late final _Translations$general$vi general = _Translations$general$vi._(_root);
  @override
  late final _Translations$receiveTab$vi receiveTab = _Translations$receiveTab$vi._(_root);
  @override
  late final _Translations$sendTab$vi sendTab = _Translations$sendTab$vi._(_root);
  @override
  late final _Translations$settingsTab$vi settingsTab = _Translations$settingsTab$vi._(_root);
  @override
  late final _Translations$troubleshootPage$vi troubleshootPage = _Translations$troubleshootPage$vi._(_root);
  @override
  late final _Translations$networkInterfacesPage$vi networkInterfacesPage = _Translations$networkInterfacesPage$vi._(_root);
  @override
  late final _Translations$receiveHistoryPage$vi receiveHistoryPage = _Translations$receiveHistoryPage$vi._(_root);
  @override
  late final _Translations$apkPickerPage$vi apkPickerPage = _Translations$apkPickerPage$vi._(_root);
  @override
  late final _Translations$selectedFilesPage$vi selectedFilesPage = _Translations$selectedFilesPage$vi._(_root);
  @override
  late final _Translations$deviceDetailsPage$vi deviceDetailsPage = _Translations$deviceDetailsPage$vi._(_root);
  @override
  late final _Translations$verifyPage$vi verifyPage = _Translations$verifyPage$vi._(_root);
  @override
  late final _Translations$receivePage$vi receivePage = _Translations$receivePage$vi._(_root);
  @override
  late final _Translations$receiveOptionsPage$vi receiveOptionsPage = _Translations$receiveOptionsPage$vi._(_root);
  @override
  late final _Translations$sendPage$vi sendPage = _Translations$sendPage$vi._(_root);
  @override
  late final _Translations$progressPage$vi progressPage = _Translations$progressPage$vi._(_root);
  @override
  late final _Translations$webSharePage$vi webSharePage = _Translations$webSharePage$vi._(_root);
  @override
  late final _Translations$webReceivePage$vi webReceivePage = _Translations$webReceivePage$vi._(_root);
  @override
  late final _Translations$aboutPage$vi aboutPage = _Translations$aboutPage$vi._(_root);
  @override
  late final _Translations$changelogPage$vi changelogPage = _Translations$changelogPage$vi._(_root);
  @override
  late final _Translations$whatsNewPage$vi whatsNewPage = _Translations$whatsNewPage$vi._(_root);
  @override
  late final _Translations$aliasGenerator$vi aliasGenerator = _Translations$aliasGenerator$vi._(_root);
  @override
  late final _Translations$dialogs$vi dialogs = _Translations$dialogs$vi._(_root);
  @override
  late final _Translations$sanitization$vi sanitization = _Translations$sanitization$vi._(_root);
  @override
  late final _Translations$tray$vi tray = _Translations$tray$vi._(_root);
  @override
  late final _Translations$web$vi web = _Translations$web$vi._(_root);
  @override
  late final _Translations$assetPicker$vi assetPicker = _Translations$assetPicker$vi._(_root);
  @override
  late final _Translations$lotus$vi lotus = _Translations$lotus$vi._(_root);
}

// Path: general
class _Translations$general$vi extends Translations$general$en {
  _Translations$general$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get accept => 'Đồng ý';
  @override
  String get accepted => 'Đã đồng ý';
  @override
  String get add => 'Thêm';
  @override
  String get advanced => 'Nâng cao';
  @override
  String get cancel => 'Hủy';
  @override
  String get close => 'Đóng';
  @override
  String get confirm => 'Xác nhận';
  @override
  String get continueStr => 'Tiếp tục';
  @override
  String get copy => 'Sao chép';
  @override
  String get copiedToClipboard => 'Đã sao chép vào bộ nhớ tạm';
  @override
  String get decline => 'Từ chối';
  @override
  String get done => 'Hoàn thành';
  @override
  String get delete => 'Xoá';
  @override
  String get edit => 'Sửa';
  @override
  String get error => 'Lỗi';
  @override
  String get example => 'Ví dụ';
  @override
  String get files => 'Tập tin';
  @override
  String get finished => 'Đã xong';
  @override
  String get hide => 'Ẩn';
  @override
  String get off => 'Tắt';
  @override
  String get offline => 'Ngoại tuyến';
  @override
  String get on => 'Bật';
  @override
  String get online => 'Trực tuyến';
  @override
  String get open => 'Mở';
  @override
  String get queue => 'Hàng chờ';
  @override
  String get quickSave => 'Lưu nhanh';
  @override
  String get quickSaveFromFavorites => 'Lưu nhanh cho "Yêu thích"';
  @override
  String get renamed => 'Đã đổi tên';
  @override
  String get reset => 'Hoàn tác thay đổi';
  @override
  String get restart => 'Khởi động lại';
  @override
  String get settings => 'Cài đặt';
  @override
  String get skipped => 'Đã bỏ qua';
  @override
  String get start => 'Bắt đầu';
  @override
  String get stop => 'Dừng';
  @override
  String get save => 'Lưu';
  @override
  String get unchanged => 'Chưa thay đổi';
  @override
  String get unknown => 'Không rõ';
  @override
  String get noItemInClipboard => 'Không có gì trong bộ nhớ tạm.';
}

// Path: receiveTab
class _Translations$receiveTab$vi extends Translations$receiveTab$en {
  _Translations$receiveTab$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhận';
  @override
  late final _Translations$receiveTab$infoBox$vi infoBox = _Translations$receiveTab$infoBox$vi._(_root);
  @override
  late final _Translations$receiveTab$quickSave$vi quickSave = _Translations$receiveTab$quickSave$vi._(_root);
  @override
  String get link => 'Nhận qua liên kết';
}

// Path: sendTab
class _Translations$sendTab$vi extends Translations$sendTab$en {
  _Translations$sendTab$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Gửi';
  @override
  late final _Translations$sendTab$selection$vi selection = _Translations$sendTab$selection$vi._(_root);
  @override
  late final _Translations$sendTab$picker$vi picker = _Translations$sendTab$picker$vi._(_root);
  @override
  String get shareIntentInfo => 'Bạn có thể dùng tính năng "Chia sẻ" trong điện thoại của bạn để lựa chọn các tập tin dễ dàng hơn.';
  @override
  String get nearbyDevices => 'Thiết bị lân cận';
  @override
  String get thisDevice => 'Thiết bị hiện tại';
  @override
  String get scan => 'Tìm kiếm thiết bị';
  @override
  String get manualSending => 'Gửi thủ công';
  @override
  String get sendMode => 'Chế độ gửi';
  @override
  late final _Translations$sendTab$sendModes$vi sendModes = _Translations$sendTab$sendModes$vi._(_root);
  @override
  String get sendModeHelp => 'Giải thích';
  @override
  String get help => 'Hãy đảm bảo thiết bị nhận cũng đang dùng cùng mạng Wi-Fi.';
  @override
  String get placeItems => 'Thả các mục vào đây để chia sẻ.';
}

// Path: settingsTab
class _Translations$settingsTab$vi extends Translations$settingsTab$en {
  _Translations$settingsTab$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Cài đặt';
  @override
  late final _Translations$settingsTab$general$vi general = _Translations$settingsTab$general$vi._(_root);
  @override
  late final _Translations$settingsTab$receive$vi receive = _Translations$settingsTab$receive$vi._(_root);
  @override
  late final _Translations$settingsTab$send$vi send = _Translations$settingsTab$send$vi._(_root);
  @override
  late final _Translations$settingsTab$network$vi network = _Translations$settingsTab$network$vi._(_root);
  @override
  late final _Translations$settingsTab$other$vi other = _Translations$settingsTab$other$vi._(_root);
  @override
  String get advancedSettings => 'Cài đặt nâng cao';
}

// Path: troubleshootPage
class _Translations$troubleshootPage$vi extends Translations$troubleshootPage$en {
  _Translations$troubleshootPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Khắc phục sự cố';
  @override
  String get subTitle => 'Ứng dụng không hoạt động như dự kiến? Bạn có thể tìm giải pháp cho những vấn đề thường gặp tại đây.';
  @override
  String get solution => 'Giải pháp:';
  @override
  String get fixButton => 'Sửa lỗi tự động';
  @override
  late final _Translations$troubleshootPage$firewall$vi firewall = _Translations$troubleshootPage$firewall$vi._(_root);
  @override
  late final _Translations$troubleshootPage$noDiscovery$vi noDiscovery = _Translations$troubleshootPage$noDiscovery$vi._(_root);
  @override
  late final _Translations$troubleshootPage$noConnection$vi noConnection = _Translations$troubleshootPage$noConnection$vi._(_root);
}

// Path: networkInterfacesPage
class _Translations$networkInterfacesPage$vi extends Translations$networkInterfacesPage$en {
  _Translations$networkInterfacesPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Giao diện mạng';
  @override
  String get info =>
      'Mặc định Lotus Share dùng mọi giao diện mạng có sẵn. Bạn có thể loại trừ mạng không mong muốn tại đây. Cần khởi động lại máy chủ để áp dụng thay đổi.';
  @override
  String get preview => 'Xem trước';
  @override
  String get whitelist => 'Danh sách cho phép';
  @override
  String get blacklist => 'Danh sách chặn';
}

// Path: receiveHistoryPage
class _Translations$receiveHistoryPage$vi extends Translations$receiveHistoryPage$en {
  _Translations$receiveHistoryPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Lịch sử';
  @override
  String get openFolder => 'Mở thư mục';
  @override
  String get deleteHistory => 'Xoá lịch sử';
  @override
  String get empty => 'Lịch sử rỗng.';
  @override
  late final _Translations$receiveHistoryPage$entryActions$vi entryActions = _Translations$receiveHistoryPage$entryActions$vi._(_root);
}

// Path: apkPickerPage
class _Translations$apkPickerPage$vi extends Translations$apkPickerPage$en {
  _Translations$apkPickerPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Ứng dụng (APK)';
  @override
  String get excludeSystemApps => 'Ẩn ứng dụng hệ thống';
  @override
  String get excludeAppsWithoutLaunchIntent => 'Ẩn ứng dụng không mở được';
  @override
  String apps({required Object n}) => '${n} ứng dụng';
}

// Path: selectedFilesPage
class _Translations$selectedFilesPage$vi extends Translations$selectedFilesPage$en {
  _Translations$selectedFilesPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get deleteAll => 'Xoá toàn bộ';
}

// Path: deviceDetailsPage
class _Translations$deviceDetailsPage$vi extends Translations$deviceDetailsPage$en {
  _Translations$deviceDetailsPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Chi tiết thiết bị';
  @override
  String get favorite => 'Yêu thích';
  @override
  String get verify => 'Xác minh';
  @override
  late final _Translations$deviceDetailsPage$info$vi info = _Translations$deviceDetailsPage$info$vi._(_root);
  @override
  late final _Translations$deviceDetailsPage$logs$vi logs = _Translations$deviceDetailsPage$logs$vi._(_root);
}

// Path: verifyPage
class _Translations$verifyPage$vi extends Translations$verifyPage$en {
  _Translations$verifyPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Xác minh';
  @override
  String get icons => 'Biểu tượng';
  @override
  String get text => 'Văn bản';
  @override
  String get question => 'Nó có giống nhau trên thiết bị kia không?';
}

// Path: receivePage
class _Translations$receivePage$vi extends Translations$receivePage$en {
  _Translations$receivePage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String subTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    n,
    one: 'muốn gửi cho bạn một tập tin',
    other: 'muốn gửi cho bạn ${n} tập tin',
  );
  @override
  String get subTitleMessage => 'đã gửi cho bạn một tin nhắn:';
  @override
  String get subTitleLink => 'đã gửi cho bạn một liên kết:';
  @override
  String get canceled => 'Người gửi đã hủy yêu cầu.';
}

// Path: receiveOptionsPage
class _Translations$receiveOptionsPage$vi extends Translations$receiveOptionsPage$en {
  _Translations$receiveOptionsPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Tuỳ chọn';
  @override
  String get destination => _root.settingsTab.receive.destination;
  @override
  String get appDirectory => '(Thư mục Lotus Share)';
  @override
  String get saveToGallery => _root.settingsTab.receive.saveToGallery;
  @override
  String get saveToGalleryOff => 'Đã tự động tắt vì có thư mục.';
}

// Path: sendPage
class _Translations$sendPage$vi extends Translations$sendPage$en {
  _Translations$sendPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String calculatingChecksum({required Object curr, required Object n}) => 'Đang tính checksum (${curr} / ${n})';
  @override
  String get waiting => 'Đang chờ phản hồi…';
  @override
  String get rejected => 'Người nhận đã từ chối yêu cầu.';
  @override
  String get tooManyAttempts => _root.web.tooManyAttempts;
  @override
  String get busy => 'Người nhận đang bận xử lý một yêu cầu khác.';
}

// Path: progressPage
class _Translations$progressPage$vi extends Translations$progressPage$en {
  _Translations$progressPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get titleSending => 'Đang gửi tập tin';
  @override
  String get titleReceiving => 'Đang nhận tập tin';
  @override
  String get savedToGallery => 'Đã lưu vào Ảnh';
  @override
  late final _Translations$progressPage$total$vi total = _Translations$progressPage$total$vi._(_root);
  @override
  late final _Translations$progressPage$remainingTime$vi remainingTime = _Translations$progressPage$remainingTime$vi._(_root);
}

// Path: webSharePage
class _Translations$webSharePage$vi extends Translations$webSharePage$en {
  _Translations$webSharePage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Chia sẻ qua liên kết';
  @override
  String get loading => 'Đang khởi động máy chủ…';
  @override
  String get stopping => 'Đang dừng máy chủ…';
  @override
  String get error => 'Đã xảy ra lỗi khi khởi động máy chủ.';
  @override
  String openLink({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    n,
    one: 'Mở liên kết trong trình duyệt:',
    other: 'Mở một trong các liên kết với trình duyệt:',
  );
  @override
  String get requests => 'Yêu cầu';
  @override
  String get noRequests => 'Hiện không có yêu cầu nào.';
  @override
  String get encryption => _root.settingsTab.network.encryption;
  @override
  String get autoAccept => 'Tự động chấp nhận yêu cầu';
  @override
  String get requirePin => 'Yêu cầu mã PIN';
  @override
  String pinHint({required Object pin}) => 'Mã PIN là "${pin}"';
  @override
  String get encryptionHint => 'Lotus Share dùng chứng chỉ tự ký. Bạn cần chấp nhận chứng chỉ này trong trình duyệt.';
  @override
  String pendingRequests({required Object n}) => 'Yêu cầu chờ: ${n}';
}

// Path: webReceivePage
class _Translations$webReceivePage$vi extends Translations$webReceivePage$en {
  _Translations$webReceivePage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhận qua liên kết';
}

// Path: aboutPage
class _Translations$aboutPage$vi extends Translations$aboutPage$en {
  _Translations$aboutPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Thông tin về Lotus Share';
  @override
  List<String> get description => [
    'Lotus Share là ứng dụng miễn phí, mã nguồn mở giúp bạn chia sẻ tập tin và tin nhắn một cách an toàn với các thiết bị ở gần qua mạng nội bộ, không cần kết nối Internet.',
    'Ứng dụng có cho cả máy tính và điện thoại. Mọi tùy chọn tải về có ở trang chủ chính thức.',
  ];
  @override
  String get author => 'Tác giả';
  @override
  String get contributors => 'Người đóng góp';
  @override
  String get packagers => 'Người đóng gói';
  @override
  String get translators => 'Người dịch';
}

// Path: changelogPage
class _Translations$changelogPage$vi extends Translations$changelogPage$en {
  _Translations$changelogPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Lịch sử thay đổi';
}

// Path: whatsNewPage
class _Translations$whatsNewPage$vi extends Translations$whatsNewPage$en {
  _Translations$whatsNewPage$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String title({required Object version}) => 'Có gì mới trong ${version}';
  @override
  late final _Translations$whatsNewPage$changes$vi changes = _Translations$whatsNewPage$changes$vi._(_root);
}

// Path: aliasGenerator
class _Translations$aliasGenerator$vi extends Translations$aliasGenerator$en {
  _Translations$aliasGenerator$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  List<String> get adjectives => [
    'Đáng Yêu',
    'Xinh Đẹp',
    'Khổng Lồ',
    'Rực Rỡ',
    'Sạch Sẽ',
    'Thông Minh',
    'Ngầu',
    'Dễ Thương',
    'Lanh Lợi',
    'Quyết Tâm',
    'Năng Động',
    'Hiệu Quả',
    'Tuyệt Vời',
    'Nhanh Nhẹn',
    'Thân Thiện',
    'Tươi Mới',
    'Hiền Lành',
    'Vui Vẻ',
    'Chăm Chỉ',
    'Bản Lĩnh',
    'Tốt Bụng',
    'Nhỏ Xinh',
    'Hiện Đại',
    'Gọn Gàng',
    'Kiên Nhẫn',
    'Lịch Sự',
    'Mạnh Mẽ',
    'Nhanh Trí',
    'Bình Tĩnh',
    'Thông Thái',
    'Tự Tin',
    'Tinh Tế',
    'Sáng Tạo',
    'Chu Đáo',
    'Vững Vàng',
    'Tài Ba',
    'Lạc Quan',
  ];
  @override
  String combination({required Object fruit, required Object adjective}) => '${fruit} ${adjective}';
  @override
  List<String> get fruits => [
    'Táo',
    'Bơ',
    'Chuối',
    'Mâm Xôi',
    'Việt Quất',
    'Bông Cải',
    'Cà Rốt',
    'Anh Đào',
    'Dừa',
    'Nho',
    'Chanh',
    'Xà Lách',
    'Xoài',
    'Dưa Lưới',
    'Nấm',
    'Hành Tây',
    'Cam',
    'Đu Đủ',
    'Đào',
    'Lê',
    'Dứa',
    'Khoai Tây',
    'Bí Ngô',
    'Mâm Xôi Đỏ',
    'Dâu Tây',
    'Cà Chua',
    'Sầu Riêng',
    'Măng Cụt',
    'Chôm Chôm',
    'Thanh Long',
    'Vải',
    'Nhãn',
    'Mít',
    'Ổi',
    'Bưởi',
    'Khế',
    'Mận',
    'Hồng Xiêm',
  ];
}

// Path: dialogs
class _Translations$dialogs$vi extends Translations$dialogs$en {
  _Translations$dialogs$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$dialogs$addFile$vi addFile = _Translations$dialogs$addFile$vi._(_root);
  @override
  late final _Translations$dialogs$openFile$vi openFile = _Translations$dialogs$openFile$vi._(_root);
  @override
  late final _Translations$dialogs$addressInput$vi addressInput = _Translations$dialogs$addressInput$vi._(_root);
  @override
  late final _Translations$dialogs$cancelSession$vi cancelSession = _Translations$dialogs$cancelSession$vi._(_root);
  @override
  late final _Translations$dialogs$cannotOpenFile$vi cannotOpenFile = _Translations$dialogs$cannotOpenFile$vi._(_root);
  @override
  late final _Translations$dialogs$encryptionDisabledNotice$vi encryptionDisabledNotice = _Translations$dialogs$encryptionDisabledNotice$vi._(_root);
  @override
  late final _Translations$dialogs$errorDialog$vi errorDialog = _Translations$dialogs$errorDialog$vi._(_root);
  @override
  late final _Translations$dialogs$favoriteDialog$vi favoriteDialog = _Translations$dialogs$favoriteDialog$vi._(_root);
  @override
  late final _Translations$dialogs$favoriteDeleteDialog$vi favoriteDeleteDialog = _Translations$dialogs$favoriteDeleteDialog$vi._(_root);
  @override
  late final _Translations$dialogs$favoriteEditDialog$vi favoriteEditDialog = _Translations$dialogs$favoriteEditDialog$vi._(_root);
  @override
  late final _Translations$dialogs$fileInfo$vi fileInfo = _Translations$dialogs$fileInfo$vi._(_root);
  @override
  late final _Translations$dialogs$fileNameInput$vi fileNameInput = _Translations$dialogs$fileNameInput$vi._(_root);
  @override
  late final _Translations$dialogs$historyClearDialog$vi historyClearDialog = _Translations$dialogs$historyClearDialog$vi._(_root);
  @override
  late final _Translations$dialogs$localNetworkUnauthorized$vi localNetworkUnauthorized = _Translations$dialogs$localNetworkUnauthorized$vi._(_root);
  @override
  late final _Translations$dialogs$messageInput$vi messageInput = _Translations$dialogs$messageInput$vi._(_root);
  @override
  late final _Translations$dialogs$noFiles$vi noFiles = _Translations$dialogs$noFiles$vi._(_root);
  @override
  late final _Translations$dialogs$noPermission$vi noPermission = _Translations$dialogs$noPermission$vi._(_root);
  @override
  late final _Translations$dialogs$notAvailableOnPlatform$vi notAvailableOnPlatform = _Translations$dialogs$notAvailableOnPlatform$vi._(_root);
  @override
  late final _Translations$dialogs$qr$vi qr = _Translations$dialogs$qr$vi._(_root);
  @override
  late final _Translations$dialogs$quickActions$vi quickActions = _Translations$dialogs$quickActions$vi._(_root);
  @override
  late final _Translations$dialogs$quickSaveNotice$vi quickSaveNotice = _Translations$dialogs$quickSaveNotice$vi._(_root);
  @override
  late final _Translations$dialogs$quickSaveFromFavoritesNotice$vi quickSaveFromFavoritesNotice =
      _Translations$dialogs$quickSaveFromFavoritesNotice$vi._(_root);
  @override
  late final _Translations$dialogs$pin$vi pin = _Translations$dialogs$pin$vi._(_root);
  @override
  late final _Translations$dialogs$sendModeHelp$vi sendModeHelp = _Translations$dialogs$sendModeHelp$vi._(_root);
  @override
  late final _Translations$dialogs$zoom$vi zoom = _Translations$dialogs$zoom$vi._(_root);
}

// Path: sanitization
class _Translations$sanitization$vi extends Translations$sanitization$en {
  _Translations$sanitization$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get empty => 'Tên tập tin không được để trống';
  @override
  String get invalid => 'Tên tập tin chứa ký tự không hợp lệ';
}

// Path: tray
class _Translations$tray$vi extends Translations$tray$en {
  _Translations$tray$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get open => _root.general.open;
  @override
  String get close => 'Thoát Lotus Share';
  @override
  String get closeWindows => 'Thoát';
}

// Path: web
class _Translations$web$vi extends Translations$web$en {
  _Translations$web$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get waiting => _root.sendPage.waiting;
  @override
  String get enterPin => 'Nhập mã PIN';
  @override
  String get invalidPin => 'Sai mã PIN';
  @override
  String get tooManyAttempts => 'Nhập sai quá nhiều lần';
  @override
  String get rejected => 'Đã từ chối';
  @override
  String get files => 'Tập tin';
  @override
  String get fileName => 'Tên';
  @override
  String get size => 'Kích thước';
}

// Path: assetPicker
class _Translations$assetPicker$vi extends Translations$assetPicker$en {
  _Translations$assetPicker$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get confirm => 'Xác nhận';
  @override
  String get cancel => 'Hủy';
  @override
  String get edit => 'Sửa';
  @override
  String get gifIndicator => 'GIF';
  @override
  String get loadFailed => 'Tải lỗi';
  @override
  String get original => 'Gốc';
  @override
  String get preview => 'Xem trước';
  @override
  String get select => 'Chọn';
  @override
  String get emptyList => 'Danh sách trống';
  @override
  String get unSupportedAssetType => 'Định dạng tập tin không được hỗ trợ.';
  @override
  String get unableToAccessAll => 'Không thể truy cập tới tất cả tập tin trong thiết bị';
  @override
  String get viewingLimitedAssetsTip => 'Chỉ hiển thị các tập tin và album mà ứng dụng có thể truy cập.';
  @override
  String get changeAccessibleLimitedAssets => 'Nhấn để cập nhật các tập tin có thể truy cập';
  @override
  String get accessAllTip =>
      'Ứng dụng chỉ có thể truy cập một số tập tin trong thiết bị. Hãy vào cài đặt hệ thống để chấp thuận ứng dụng có thể truy cập tất cả media trong thiết bị.';
  @override
  String get goToSystemSettings => 'Truy cập cài đặt hệ thống';
  @override
  String get accessLimitedAssets => 'Tiếp tục với truy cập bị giới hạn';
  @override
  String get accessiblePathName => 'Các tập tin có thể truy cập';
  @override
  String get sTypeAudioLabel => 'Âm thanh';
  @override
  String get sTypeImageLabel => 'Ảnh';
  @override
  String get sTypeVideoLabel => 'Video';
  @override
  String get sTypeOtherLabel => 'Phương tiện khác';
  @override
  String get sActionPlayHint => 'phát';
  @override
  String get sActionPreviewHint => 'xem trước';
  @override
  String get sActionSelectHint => 'chọn';
  @override
  String get sActionSwitchPathLabel => 'đổi đường dẫn';
  @override
  String get sActionUseCameraHint => 'dùng camera';
  @override
  String get sNameDurationLabel => 'thời lượng';
  @override
  String get sUnitAssetCountLabel => 'số lượng';
}

// Path: lotus
class _Translations$lotus$vi extends Translations$lotus$en {
  _Translations$lotus$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String version({required Object version}) => 'Phiên bản: ${version}';
  @override
  String copyright({required Object year}) => '© ${year} TsuMIND';
  @override
  String get homepage => 'Trang chủ';
  @override
  String get licenseNotices => 'Giấy phép và bản quyền';
  @override
  String get debugging => 'Gỡ lỗi';
  @override
  String get selectMultipleApps => 'Chọn nhiều ứng dụng';
  @override
  String error({required Object message}) => 'Lỗi: ${message}';
  @override
  String get identityMismatch => 'Thiết bị này không chứng minh được là thiết bị đã lưu. Không gửi tệp. Hãy kiểm tra lại mạng rồi thử lại.';
  @override
  String pinTooShort({required Object n}) => 'Mã PIN cần ít nhất ${n} ký tự';
  @override
  String addApps({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    n,
    other: 'Thêm ${n} ứng dụng',
  );
  @override
  late final _Translations$lotus$updateRequired$vi updateRequired = _Translations$lotus$updateRequired$vi._(_root);
  @override
  late final _Translations$lotus$updateBadge$vi updateBadge = _Translations$lotus$updateBadge$vi._(_root);
  @override
  late final _Translations$lotus$localNetworkIos$vi localNetworkIos = _Translations$lotus$localNetworkIos$vi._(_root);
  @override
  late final _Translations$lotus$updateAvailable$vi updateAvailable = _Translations$lotus$updateAvailable$vi._(_root);
  @override
  late final _Translations$lotus$updateFlow$vi updateFlow = _Translations$lotus$updateFlow$vi._(_root);
  @override
  late final _Translations$lotus$oldApp$vi oldApp = _Translations$lotus$oldApp$vi._(_root);
  @override
  late final _Translations$lotus$unofficial$vi unofficial = _Translations$lotus$unofficial$vi._(_root);
  @override
  late final _Translations$lotus$backup$vi backup = _Translations$lotus$backup$vi._(_root);
  @override
  late final _Translations$lotus$messageInput$vi messageInput = _Translations$lotus$messageInput$vi._(_root);
  @override
  late final _Translations$lotus$openExternal$vi openExternal = _Translations$lotus$openExternal$vi._(_root);
}

// Path: receiveTab.infoBox
class _Translations$receiveTab$infoBox$vi extends Translations$receiveTab$infoBox$en {
  _Translations$receiveTab$infoBox$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get ip => 'IP:';
  @override
  String get port => 'Cổng:';
  @override
  String get alias => 'Tên thiết bị:';
}

// Path: receiveTab.quickSave
class _Translations$receiveTab$quickSave$vi extends Translations$receiveTab$quickSave$en {
  _Translations$receiveTab$quickSave$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get off => _root.general.off;
  @override
  String get favorites => 'Yêu thích';
  @override
  String get on => _root.general.on;
}

// Path: sendTab.selection
class _Translations$sendTab$selection$vi extends Translations$sendTab$selection$en {
  _Translations$sendTab$selection$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Lựa chọn';
  @override
  String files({required Object files}) => 'Tập tin: ${files}';
  @override
  String size({required Object size}) => 'Kích thước: ${size}';
}

// Path: sendTab.picker
class _Translations$sendTab$picker$vi extends Translations$sendTab$picker$en {
  _Translations$sendTab$picker$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get file => 'Tập tin';
  @override
  String get folder => 'Thư mục';
  @override
  String get media => 'Ảnh/Video';
  @override
  String get text => 'Văn bản';
  @override
  String get app => 'Ứng dụng';
  @override
  String get clipboard => 'Dán';
}

// Path: sendTab.sendModes
class _Translations$sendTab$sendModes$vi extends Translations$sendTab$sendModes$en {
  _Translations$sendTab$sendModes$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get single => 'Một người nhận';
  @override
  String get multiple => 'Nhiều người nhận';
  @override
  String get link => 'Chia sẻ liên kết';
}

// Path: settingsTab.general
class _Translations$settingsTab$general$vi extends Translations$settingsTab$general$en {
  _Translations$settingsTab$general$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Chung';
  @override
  String get brightness => 'Giao diện';
  @override
  late final _Translations$settingsTab$general$brightnessOptions$vi brightnessOptions = _Translations$settingsTab$general$brightnessOptions$vi._(
    _root,
  );
  @override
  String get color => 'Màu sắc';
  @override
  late final _Translations$settingsTab$general$colorOptions$vi colorOptions = _Translations$settingsTab$general$colorOptions$vi._(_root);
  @override
  String get language => 'Ngôn ngữ';
  @override
  late final _Translations$settingsTab$general$languageOptions$vi languageOptions = _Translations$settingsTab$general$languageOptions$vi._(_root);
  @override
  String get saveWindowPlacement => 'Lưu vị trí cửa sổ khi thoát';
  @override
  String get saveWindowPlacementWindows => 'Lưu vị trí cửa sổ sau khi thoát ứng dụng';
  @override
  String get alwaysOnTop => 'Luôn hiển thị trên cùng';
  @override
  String get alwaysOnTopUnavailable => 'Không hỗ trợ trên Wayland';
  @override
  String get minimizeToTray => 'Thu nhỏ xuống khay hệ thống/thanh menu khi đóng';
  @override
  String get launchAtStartup => 'Tự khởi động sau khi đăng nhập';
  @override
  String get launchMinimized => 'Tự khởi động: Chạy ẩn';
  @override
  String get showInContextMenu => 'Hiển thị Lotus Share trong menu chuột phải';
  @override
  String get animations => 'Hoạt ảnh';
}

// Path: settingsTab.receive
class _Translations$settingsTab$receive$vi extends Translations$settingsTab$receive$en {
  _Translations$settingsTab$receive$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhận';
  @override
  String get quickSave => _root.general.quickSave;
  @override
  String get quickSaveFromFavorites => _root.general.quickSaveFromFavorites;
  @override
  String get requirePin => _root.webSharePage.requirePin;
  @override
  String get autoFinish => 'Tự động hoàn thành';
  @override
  String get destination => 'Lưu vào thư mục';
  @override
  String get downloads => '(Thư mục Tải về)';
  @override
  String get saveToGallery => 'Lưu ảnh, video vào thư viện';
  @override
  String get saveToHistory => 'Lưu vào lịch sử';
  @override
  String get verifyChecksums => 'Kiểm tra mã checksum khi nhận tệp';
}

// Path: settingsTab.send
class _Translations$settingsTab$send$vi extends Translations$settingsTab$send$en {
  _Translations$settingsTab$send$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Gửi';
  @override
  String get shareViaLinkAutoAccept => 'Chia sẻ qua liên kết: Tự động chấp nhận';
  @override
  String get createChecksums => 'Tạo mã checksum khi gửi tệp';
}

// Path: settingsTab.network
class _Translations$settingsTab$network$vi extends Translations$settingsTab$network$en {
  _Translations$settingsTab$network$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Mạng';
  @override
  String get needRestart => 'Khởi động lại máy chủ để áp dụng cài đặt!';
  @override
  String get server => 'Máy chủ';
  @override
  String get alias => 'Tên thiết bị';
  @override
  String get deviceType => 'Loại thiết bị';
  @override
  String get deviceModel => 'Mẫu thiết bị';
  @override
  String get port => 'Cổng';
  @override
  String get network => 'Giao diện mạng';
  @override
  late final _Translations$settingsTab$network$networkOptions$vi networkOptions = _Translations$settingsTab$network$networkOptions$vi._(_root);
  @override
  String get discoveryTimeout => 'Thời gian chờ tìm kiếm';
  @override
  String get useSystemName => 'Dùng tên hệ thống';
  @override
  String get generateRandomAlias => 'Tạo tên ngẫu nhiên';
  @override
  String portWarning({required Object defaultPort}) =>
      'Các thiết bị khác có thể không tìm thấy bạn vì bạn đang dùng cổng tùy chỉnh. (mặc định: ${defaultPort})';
  @override
  String get encryption => 'Mã hoá';
  @override
  String get multicastGroup => 'Địa chỉ multicast';
  @override
  String multicastGroupWarning({required Object defaultMulticast}) =>
      'Các thiết bị khác có thể không tìm thấy bạn vì bạn đang dùng địa chỉ multicast tùy chỉnh. (mặc định: ${defaultMulticast})';
}

// Path: settingsTab.other
class _Translations$settingsTab$other$vi extends Translations$settingsTab$other$en {
  _Translations$settingsTab$other$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Khác';
  @override
  String get privacyPolicy => 'Chính sách quyền riêng tư';
  @override
  String get termsOfUse => 'Điều khoản sử dụng';
}

// Path: troubleshootPage.firewall
class _Translations$troubleshootPage$firewall$vi extends Translations$troubleshootPage$firewall$en {
  _Translations$troubleshootPage$firewall$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get symptom => 'Ứng dụng có thể gửi tập tin tới các thiết bị khác, nhưng các thiết bị khác không thể gửi tập tin đến thiết bị này.';
  @override
  String solution({required Object port}) =>
      'Nhiều khả năng đây là do tường lửa. Bạn có thể khắc phục bằng cách cho phép kết nối đến (UDP và TCP) trên cổng ${port}.';
  @override
  String get openFirewall => 'Mở tường lửa';
}

// Path: troubleshootPage.noDiscovery
class _Translations$troubleshootPage$noDiscovery$vi extends Translations$troubleshootPage$noDiscovery$en {
  _Translations$troubleshootPage$noDiscovery$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get symptom => 'Thiết bị này không thể tìm thấy thiết bị khác.';
  @override
  String get solution =>
      'Hãy đảm bảo các thiết bị cùng một mạng Wi-Fi và dùng chung cấu hình (cổng, địa chỉ multicast, mã hóa). Bạn có thể thử nhập thủ công địa chỉ IP của thiết bị đích. Nếu cách đó hoạt động, hãy thêm thiết bị vào Yêu thích để lần sau được tự động tìm thấy.';
}

// Path: troubleshootPage.noConnection
class _Translations$troubleshootPage$noConnection$vi extends Translations$troubleshootPage$noConnection$en {
  _Translations$troubleshootPage$noConnection$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get symptom => 'Hai thiết bị không tìm thấy nhau và cũng không chia sẻ được tập tin.';
  @override
  String get solution =>
      'Sự cố xảy ra ở cả hai phía? Nếu vậy, hãy đảm bảo hai thiết bị cùng một mạng Wi-Fi và dùng chung cấu hình (cổng, địa chỉ multicast, mã hóa). Một số mạng Wi-Fi không cho các thiết bị kết nối trực tiếp với nhau (cách ly máy khách); khi đó bạn cần tắt tùy chọn này trong cài đặt bộ định tuyến (router).';
}

// Path: receiveHistoryPage.entryActions
class _Translations$receiveHistoryPage$entryActions$vi extends Translations$receiveHistoryPage$entryActions$en {
  _Translations$receiveHistoryPage$entryActions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get open => 'Mở tập tin';
  @override
  String get showInFolder => 'Hiển thị trong thư mục';
  @override
  String get info => 'Thông tin';
  @override
  String get deleteFromHistory => 'Xoá khỏi lịch sử';
}

// Path: deviceDetailsPage.info
class _Translations$deviceDetailsPage$info$vi extends Translations$deviceDetailsPage$info$en {
  _Translations$deviceDetailsPage$info$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get name => 'Tên';
  @override
  String get address => 'Địa chỉ';
  @override
  String get version => 'Phiên bản';
  @override
  String protocol({required Object version}) => 'Giao thức v${version}';
}

// Path: deviceDetailsPage.logs
class _Translations$deviceDetailsPage$logs$vi extends Translations$deviceDetailsPage$logs$en {
  _Translations$deviceDetailsPage$logs$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhật ký';
  @override
  String get empty => 'Không có nhật ký nào.';
  @override
  String discovered({required Object protocol, required Object host}) => 'Được phát hiện qua ${protocol} (${host})';
  @override
  String updated({required Object protocol, required Object host}) => 'Được cập nhật qua ${protocol} (${host})';
}

// Path: progressPage.total
class _Translations$progressPage$total$vi extends Translations$progressPage$total$en {
  _Translations$progressPage$total$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$progressPage$total$title$vi title = _Translations$progressPage$total$title$vi._(_root);
  @override
  String count({required Object curr, required Object n}) => 'Tập tin: ${curr} / ${n}';
  @override
  String size({required Object curr, required Object n}) => 'Kích thước: ${curr} / ${n}';
  @override
  String speed({required Object speed}) => 'Tốc độ: ${speed}/s';
}

// Path: progressPage.remainingTime
class _Translations$progressPage$remainingTime$vi extends Translations$progressPage$remainingTime$en {
  _Translations$progressPage$remainingTime$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String minutesUnit({required num m}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    m,
    other: '${m} phút',
  );
  @override
  String hoursUnit({required num h}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    h,
    other: '${h} giờ',
  );
  @override
  String minutes({required Object m, required Object ss}) => '${m}:${ss}';
  @override
  String hours({required num h, required num m}) =>
      '${_root.progressPage.remainingTime.hoursUnit(h: h)} ${_root.progressPage.remainingTime.minutesUnit(m: m)}';
}

// Path: whatsNewPage.changes
class _Translations$whatsNewPage$changes$vi extends Translations$whatsNewPage$changes$en {
  _Translations$whatsNewPage$changes$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$whatsNewPage$changes$v1_18_0$vi v1_18_0 = _Translations$whatsNewPage$changes$v1_18_0$vi._(_root);
}

// Path: dialogs.addFile
class _Translations$dialogs$addFile$vi extends Translations$dialogs$addFile$en {
  _Translations$dialogs$addFile$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Thêm vào lựa chọn';
  @override
  String get content => 'Bạn muốn thêm mục nào?';
}

// Path: dialogs.openFile
class _Translations$dialogs$openFile$vi extends Translations$dialogs$openFile$en {
  _Translations$dialogs$openFile$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Mở tệp tin';
  @override
  String get content => 'Bạn có muốn mở tập tin vừa nhận được không?';
}

// Path: dialogs.addressInput
class _Translations$dialogs$addressInput$vi extends Translations$dialogs$addressInput$en {
  _Translations$dialogs$addressInput$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhập địa chỉ';
  @override
  String get hashtag => 'Số cuối (#)';
  @override
  String get ip => 'Địa chỉ IP';
  @override
  String get recentlyUsed => 'Sử dụng gần đây: ';
}

// Path: dialogs.cancelSession
class _Translations$dialogs$cancelSession$vi extends Translations$dialogs$cancelSession$en {
  _Translations$dialogs$cancelSession$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Hủy truyền tập tin';
  @override
  String get content => 'Bạn có thật sự muốn hủy quá trình truyền tập tin?';
}

// Path: dialogs.cannotOpenFile
class _Translations$dialogs$cannotOpenFile$vi extends Translations$dialogs$cannotOpenFile$en {
  _Translations$dialogs$cannotOpenFile$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Không thể mở tập tin';
  @override
  String content({required Object file}) => 'Không thể mở "${file}". Tập tin có thể đã bị di chuyển, đổi tên hoặc xóa.';
}

// Path: dialogs.encryptionDisabledNotice
class _Translations$dialogs$encryptionDisabledNotice$vi extends Translations$dialogs$encryptionDisabledNotice$en {
  _Translations$dialogs$encryptionDisabledNotice$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Mã hoá đã tắt';
  @override
  String get content => 'Kết nối hiện đang hoạt động trên giao thức HTTP. Để dùng HTTPS, hãy bật mã hoá.';
}

// Path: dialogs.errorDialog
class _Translations$dialogs$errorDialog$vi extends Translations$dialogs$errorDialog$en {
  _Translations$dialogs$errorDialog$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => _root.general.error;
}

// Path: dialogs.favoriteDialog
class _Translations$dialogs$favoriteDialog$vi extends Translations$dialogs$favoriteDialog$en {
  _Translations$dialogs$favoriteDialog$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Yêu thích';
  @override
  String get noFavorites => 'Hiện không có thiết bị yêu thích.';
  @override
  String get addFavorite => 'Thêm';
}

// Path: dialogs.favoriteDeleteDialog
class _Translations$dialogs$favoriteDeleteDialog$vi extends Translations$dialogs$favoriteDeleteDialog$en {
  _Translations$dialogs$favoriteDeleteDialog$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Xoá khỏi yêu thích';
  @override
  String content({required Object name}) => 'Bạn có chắc chắn muốn xoá "${name}" khỏi yêu thích?';
}

// Path: dialogs.favoriteEditDialog
class _Translations$dialogs$favoriteEditDialog$vi extends Translations$dialogs$favoriteEditDialog$en {
  _Translations$dialogs$favoriteEditDialog$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get titleAdd => 'Thêm vào yêu thích';
  @override
  String get titleEdit => 'Chỉnh sửa';
  @override
  String get name => 'Tên thiết bị';
  @override
  String get auto => '(tự động)';
  @override
  String get ip => 'Địa chỉ IP';
  @override
  String get port => 'Cổng';
  @override
  String get invalidPort => 'Nhập một số nguyên từ 1 đến 65535.';
}

// Path: dialogs.fileInfo
class _Translations$dialogs$fileInfo$vi extends Translations$dialogs$fileInfo$en {
  _Translations$dialogs$fileInfo$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Thông tin tập tin';
  @override
  String get fileName => 'Tên:';
  @override
  String get path => 'Đường dẫn:';
  @override
  String get size => 'Kích thước:';
  @override
  String get sender => 'Người gửi:';
  @override
  String get time => 'Thời gian:';
}

// Path: dialogs.fileNameInput
class _Translations$dialogs$fileNameInput$vi extends Translations$dialogs$fileNameInput$en {
  _Translations$dialogs$fileNameInput$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhập tên tập tin';
  @override
  String original({required Object original}) => 'Ban đầu: ${original}';
}

// Path: dialogs.historyClearDialog
class _Translations$dialogs$historyClearDialog$vi extends Translations$dialogs$historyClearDialog$en {
  _Translations$dialogs$historyClearDialog$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Xoá lịch sử';
  @override
  String get content => 'Bạn có chắc chắn muốn xoá toàn bộ lịch sử?';
}

// Path: dialogs.localNetworkUnauthorized
class _Translations$dialogs$localNetworkUnauthorized$vi extends Translations$dialogs$localNetworkUnauthorized$en {
  _Translations$dialogs$localNetworkUnauthorized$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => _root.dialogs.noPermission.title;
  @override
  String get description =>
      'Lotus Share không thể tìm thấy thiết bị khác khi chưa được cấp quyền quét mạng nội bộ. Vui lòng cấp quyền này trong cài đặt.';
  @override
  String get gotoSettings => 'Cài đặt';
}

// Path: dialogs.messageInput
class _Translations$dialogs$messageInput$vi extends Translations$dialogs$messageInput$en {
  _Translations$dialogs$messageInput$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhập tin nhắn';
  @override
  String get multiline => 'Nhiều dòng';
}

// Path: dialogs.noFiles
class _Translations$dialogs$noFiles$vi extends Translations$dialogs$noFiles$en {
  _Translations$dialogs$noFiles$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Không có tập tin nào được chọn';
  @override
  String get content => 'Vui lòng chọn ít nhất một tập tin.';
}

// Path: dialogs.noPermission
class _Translations$dialogs$noPermission$vi extends Translations$dialogs$noPermission$en {
  _Translations$dialogs$noPermission$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Chưa được cấp quyền';
  @override
  String get content => 'Bạn chưa cấp các quyền cần thiết. Vui lòng cấp quyền cho ứng dụng trong cài đặt.';
}

// Path: dialogs.notAvailableOnPlatform
class _Translations$dialogs$notAvailableOnPlatform$vi extends Translations$dialogs$notAvailableOnPlatform$en {
  _Translations$dialogs$notAvailableOnPlatform$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Không khả dụng';
  @override
  String get content => 'Tính năng chỉ có trên:';
}

// Path: dialogs.qr
class _Translations$dialogs$qr$vi extends Translations$dialogs$qr$en {
  _Translations$dialogs$qr$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Mã QR';
}

// Path: dialogs.quickActions
class _Translations$dialogs$quickActions$vi extends Translations$dialogs$quickActions$en {
  _Translations$dialogs$quickActions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Thao tác nhanh';
  @override
  String get counter => 'Bộ đếm';
  @override
  String get prefix => 'Tiền tố';
  @override
  String get padZero => 'Thêm số 0 ở đầu';
  @override
  String get sortBeforeCount => 'Sắp xếp theo bảng chữ cái trước (A-Z)';
  @override
  String get random => 'Ngẫu nhiên';
}

// Path: dialogs.quickSaveNotice
class _Translations$dialogs$quickSaveNotice$vi extends Translations$dialogs$quickSaveNotice$en {
  _Translations$dialogs$quickSaveNotice$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => _root.general.quickSave;
  @override
  String get content => 'Yêu cầu gửi tập tin giờ được tự động chấp nhận. Lưu ý: mọi người trong cùng mạng nội bộ đều có thể gửi tập tin cho bạn.';
}

// Path: dialogs.quickSaveFromFavoritesNotice
class _Translations$dialogs$quickSaveFromFavoritesNotice$vi extends Translations$dialogs$quickSaveFromFavoritesNotice$en {
  _Translations$dialogs$quickSaveFromFavoritesNotice$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => _root.general.quickSaveFromFavorites;
  @override
  List<String> get content => [
    'Yêu cầu gửi tập tin từ các thiết bị trong danh sách Yêu thích giờ được tự động chấp nhận.',
  ];
}

// Path: dialogs.pin
class _Translations$dialogs$pin$vi extends Translations$dialogs$pin$en {
  _Translations$dialogs$pin$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Nhập mã PIN';
}

// Path: dialogs.sendModeHelp
class _Translations$dialogs$sendModeHelp$vi extends Translations$dialogs$sendModeHelp$en {
  _Translations$dialogs$sendModeHelp$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Chế độ gửi';
  @override
  String get single => 'Gửi tập tin tới một người nhận. Lựa chọn sẽ được xoá sau khi quá trình gửi hoàn thành.';
  @override
  String get multiple => 'Gửi tập tin tới nhiều người nhận. Lựa chọn sẽ không bị xoá.';
  @override
  String get link => 'Người nhận chưa cài đặt Lotus Share có thể nhận tập tin bằng cách mở liên kết trong trình duyệt.';
}

// Path: dialogs.zoom
class _Translations$dialogs$zoom$vi extends Translations$dialogs$zoom$en {
  _Translations$dialogs$zoom$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Đường dẫn';
}

// Path: lotus.updateRequired
class _Translations$lotus$updateRequired$vi extends Translations$lotus$updateRequired$en {
  _Translations$lotus$updateRequired$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Cần cập nhật Lotus Share';
  @override
  String body({required Object latest, required Object current}) =>
      'Đã có phiên bản ${latest}. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản ${current} không còn được sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.';
  @override
  String get download => 'Tải bản mới';
  @override
  String get exit => 'Thoát';
  @override
  String get export => 'Xuất dữ liệu';
}

// Path: lotus.updateBadge
class _Translations$lotus$updateBadge$vi extends Translations$lotus$updateBadge$en {
  _Translations$lotus$updateBadge$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get warning => 'Có phiên bản mới - cần cập nhật';
  @override
  String get critical => 'Đã cũ nhiều phiên bản - cần cập nhật ngay';
}

// Path: lotus.localNetworkIos
class _Translations$lotus$localNetworkIos$vi extends Translations$lotus$localNetworkIos$en {
  _Translations$lotus$localNetworkIos$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get denied =>
      'iPhone đang chặn Lotus Share kết nối trong Wi-Fi nên không tìm thấy thiết bị và không gửi, nhận được tệp. Hãy mở Cài đặt, bật Mạng cục bộ cho Lotus Share rồi quay lại đây.';
  @override
  String get symptom => 'iPhone không tìm thấy thiết bị nào và cũng không gửi, nhận được tệp.';
  @override
  String get solution =>
      'Có thể quyền Mạng cục bộ đang tắt. Mở Cài đặt, bật Mạng cục bộ cho Lotus Share rồi quay lại đây. Nếu quyền đã bật mà vẫn lỗi, hãy tắt rồi bật lại, hoặc khởi động lại iPhone.';
  @override
  String get openSettings => 'Mở Cài đặt';
}

// Path: lotus.updateAvailable
class _Translations$lotus$updateAvailable$vi extends Translations$lotus$updateAvailable$en {
  _Translations$lotus$updateAvailable$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String title({required Object latest}) => 'Đã có Lotus Share ${latest}';
  @override
  String body({required Object current}) => 'Bạn đang dùng phiên bản ${current}. Bản mới có sửa lỗi và cải tiến.';
  @override
  String get update => 'Cập nhật';
  @override
  String get later => 'Để sau';
}

// Path: lotus.updateFlow
class _Translations$lotus$updateFlow$vi extends Translations$lotus$updateFlow$en {
  _Translations$lotus$updateFlow$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get updateNow => 'Cập nhật ngay';
  @override
  String get manual => 'Tải thủ công';
  @override
  String get retry => 'Thử lại';
  @override
  String downloading({required Object percent, required Object received, required Object total}) => 'Đang tải ${percent}% (${received} / ${total})';
  @override
  String get preparing => 'Đang chuẩn bị tải bản cập nhật…';
  @override
  String get installingWindows => 'Đang cài đặt. Lotus Share sẽ tự đóng và mở lại.';
  @override
  String get installingScoop => 'Đang cập nhật qua Scoop. Lotus Share sẽ tự đóng và mở lại.';
  @override
  String get installingAndroid => 'Hãy xác nhận cài đặt trên màn hình của Android. Lotus Share sẽ tự mở lại sau khi cài.';
  @override
  String get errorNetwork => 'Không tải được bản cập nhật. Hãy kiểm tra kết nối Internet rồi thử lại.';
  @override
  String get errorIntegrity => 'Gói tải về không qua được phép kiểm an toàn nên đã bị xoá. Bản đang dùng vẫn nguyên vẹn.';
  @override
  String get errorNotNewer => 'Chưa tìm thấy gói cập nhật mới hơn bản đang dùng. Hãy thử lại sau.';
  @override
  String get errorUnsupported => 'Bản cài này chưa tự cập nhật được. Hãy tải thủ công bản mới.';
  @override
  String get errorStorage => 'Không ghi được tệp cập nhật (thiếu dung lượng hoặc tệp đang bị khoá).';
  @override
  String get errorBusy => 'Đang có một lượt cập nhật khác. Hãy thử lại sau giây lát.';
  @override
  String get errorInstallCancelled => 'Bạn đã huỷ cài đặt. Bản đang dùng vẫn giữ nguyên.';
  @override
  String get errorInstallFailed => 'Cài đặt không thành công. Bản đang dùng vẫn giữ nguyên.';
  @override
  String get transferTitle => 'Đang gửi hoặc nhận tệp';
  @override
  String get transferBody => 'Cập nhật sẽ dừng việc gửi hoặc nhận tệp đang chạy. Bạn muốn đợi xong rồi cập nhật?';
  @override
  String get transferWait => 'Đợi xong';
  @override
  String get transferUpdate => 'Vẫn cập nhật';
  @override
  String get previousIncomplete => 'Lần cập nhật trước chưa hoàn tất. Bạn vẫn đang dùng bản cũ; hãy thử lại hoặc tải thủ công.';
  @override
  String get installingNewApp => 'Hãy xác nhận cài đặt trên màn hình của Android.';
  @override
  String get newAppConfirm =>
      'Từ phiên bản này, Lotus Share được cài thành một ứng dụng mới bên cạnh bản đang dùng. Thiết bị yêu thích và cài đặt không tự chuyển sang: hãy bấm Xuất dữ liệu trước để lưu ra tệp, rồi cài bản mới. Tên thiết bị, mã PIN, danh sách mạng và thư mục lưu không có trong tệp nên phải đặt lại ở bản mới; lịch sử nhận không chuyển được, và thiết bị khác đã lưu máy này sẽ cần thêm lại.';
  @override
  String get newAppInstall => 'Cài bản mới';
  @override
  String get newAppInstalled =>
      'Bản mới đã có trên máy. Hãy mở bản mới, vào Cài đặt > Sao lưu ra tệp > Nhập từ tệp và chọn tệp đã xuất. Hãy đặt lại mã PIN và danh sách mạng nếu bạn đang dùng, rồi quay lại đây để gỡ bản cũ. Nếu chưa xuất dữ liệu, hãy xuất trước khi gỡ.';
  @override
  String get newAppOpen => 'Mở bản mới';
  @override
  String get newAppRemoveOld => 'Gỡ bản cũ';
}

// Path: lotus.oldApp
class _Translations$lotus$oldApp$vi extends Translations$lotus$oldApp$en {
  _Translations$lotus$oldApp$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Bản Lotus Share cũ còn trên máy';
  @override
  String get body =>
      'Bản cũ không nhận cập nhật nữa. Nếu chưa chuyển thiết bị yêu thích và cài đặt sang đây: mở bản cũ và xuất dữ liệu ra tệp, rồi bấm Nhập dữ liệu ở đây. Gỡ bản cũ sẽ xoá hẳn dữ liệu chưa xuất.';
  @override
  String get later => 'Để sau';
  @override
  String get import => 'Nhập dữ liệu';
  @override
  String get remove => 'Gỡ bản cũ';
}

// Path: lotus.unofficial
class _Translations$lotus$unofficial$vi extends Translations$lotus$unofficial$en {
  _Translations$lotus$unofficial$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Phiên bản không chính thức';
  @override
  String get body =>
      'Ứng dụng này đã bị sửa đổi hoặc không được tải từ nguồn chính thức nên không thể kết nối với hệ thống TsuMIND. Hãy tải bản chính thức tại tsumind.com.';
  @override
  String get download => 'Tải bản chính thức';
  @override
  String get export => 'Xuất dữ liệu';
}

// Path: lotus.backup
class _Translations$lotus$backup$vi extends Translations$lotus$backup$en {
  _Translations$lotus$backup$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Sao lưu ra tệp (miễn phí)';
  @override
  String get description =>
      'Lưu thiết bị yêu thích và các cài đặt không gắn với máy này vào một tệp JSON do bạn tự giữ, hoặc khôi phục từ tệp đó. Tên thiết bị, khóa, mã PIN, thư mục lưu và lịch sử nhận không bao giờ có trong tệp. Không có gì được gửi lên internet.';
  @override
  String get export => 'Xuất ra tệp';
  @override
  String get import => 'Nhập từ tệp';
  @override
  String exported({required Object path}) => 'Đã lưu vào ${path}';
  @override
  String imported({required Object n}) => 'Đã khôi phục ${n} thiết bị yêu thích mới và các cài đặt trong tệp';
  @override
  String get errorInvalid => 'Đây không phải tệp sao lưu của Lotus Share';
  @override
  String get errorNewer => 'Tệp này do bản Lotus Share mới hơn tạo. Hãy cập nhật ứng dụng trước.';
  @override
  String get errorWrite => 'Không lưu được tệp';
}

// Path: lotus.messageInput
class _Translations$lotus$messageInput$vi extends Translations$lotus$messageInput$en {
  _Translations$lotus$messageInput$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get paste => 'Dán';
  @override
  String get clear => 'Xoá';
  @override
  String get clipboardEmpty => 'Bộ nhớ tạm không có văn bản';
  @override
  String characters({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('vi'))(
    n,
    other: '${n} ký tự',
  );
}

// Path: lotus.openExternal
class _Translations$lotus$openExternal$vi extends Translations$lotus$openExternal$en {
  _Translations$lotus$openExternal$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String title({required Object destination, required Object host}) => 'Mở ${destination} trên ${host}?';
  @override
  String get body => 'Lotus Share sẽ mở trình duyệt của bạn tới địa chỉ dưới đây. Bạn có thể quay lại Lotus Share bất cứ lúc nào.';
  @override
  String get bodyReceived => 'Liên kết này do thiết bị khác gửi tới. Chỉ mở khi bạn tin người gửi và nhận ra địa chỉ dưới đây.';
  @override
  String open({required Object destination}) => 'Mở ${destination}';
  @override
  String get homepage => 'trang chủ';
  @override
  String get product => 'trang sản phẩm';
  @override
  String get privacy => 'chính sách quyền riêng tư';
  @override
  String get terms => 'điều khoản sử dụng';
  @override
  String get download => 'trang tải về';
  @override
  String get link => 'liên kết';
}

// Path: settingsTab.general.brightnessOptions
class _Translations$settingsTab$general$brightnessOptions$vi extends Translations$settingsTab$general$brightnessOptions$en {
  _Translations$settingsTab$general$brightnessOptions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get system => 'Hệ thống';
  @override
  String get dark => 'Tối';
  @override
  String get light => 'Sáng';
}

// Path: settingsTab.general.colorOptions
class _Translations$settingsTab$general$colorOptions$vi extends Translations$settingsTab$general$colorOptions$en {
  _Translations$settingsTab$general$colorOptions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get system => 'Hệ thống';
  @override
  String get oled => 'OLED';
  @override
  String get custom => 'Tùy chỉnh';
}

// Path: settingsTab.general.languageOptions
class _Translations$settingsTab$general$languageOptions$vi extends Translations$settingsTab$general$languageOptions$en {
  _Translations$settingsTab$general$languageOptions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get system => 'Hệ thống';
}

// Path: settingsTab.network.networkOptions
class _Translations$settingsTab$network$networkOptions$vi extends Translations$settingsTab$network$networkOptions$en {
  _Translations$settingsTab$network$networkOptions$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String get all => 'Tất cả';
  @override
  String get filtered => 'Đã lọc';
}

// Path: progressPage.total.title
class _Translations$progressPage$total$title$vi extends Translations$progressPage$total$title$en {
  _Translations$progressPage$total$title$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  String sending({required Object time}) => 'Tổng tiến độ (${time})';
  @override
  String get finishedError => 'Kết thúc với lỗi';
  @override
  String get canceledSender => 'Đã huỷ bởi người gửi';
  @override
  String get canceledReceiver => 'Đã huỷ bởi người nhận';
}

// Path: whatsNewPage.changes.v1_18_0
class _Translations$whatsNewPage$changes$v1_18_0$vi extends Translations$whatsNewPage$changes$v1_18_0$en with WhatsNewStrings {
  _Translations$whatsNewPage$changes$v1_18_0$vi._(TranslationsVi root) : this._root = root, super.internal(root);

  final TranslationsVi _root; // ignore: unused_field

  // Translations
  @override
  List<String> get changes => [
    'Mã hóa không còn làm chậm quá trình truyền tệp. Nó đã được bật lại trên thiết bị này nếu trước đây bạn đã tắt.',
    'Yêu cầu từ các thiết bị yêu thích giờ được chấp nhận tự động. Tính năng này được bật mặc định và có thể tắt trong cài đặt.',
    'Trên Android, quá trình truyền tệp tiếp tục khi ứng dụng ở chế độ nền hoặc màn hình tắt. Trên iOS, ứng dụng vẫn phải ở trên nền trước.',
  ];
}
