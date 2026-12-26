import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Phía Dart báo qua kênh, tính mọi lượt gửi và nhận (`foreground_service.dart`).
  private var dangTruyen = false
  private var viecNen = UIBackgroundTaskIdentifier.invalid

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let tin = NotificationCenter.default
    tin.addObserver(self, selector: #selector(xinChayNen), name: UIApplication.didEnterBackgroundNotification, object: nil)
    tin.addObserver(self, selector: #selector(thoiChayNen), name: UIApplication.willEnterForegroundNotification, object: nil)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Đang truyền tệp mà chuyển ứng dụng hay khoá màn hình: xin iOS thêm thời gian (khoảng 30 giây) để truyền nốt.
  @objc private func xinChayNen() {
    guard dangTruyen, viecNen == .invalid else { return }
    viecNen = UIApplication.shared.beginBackgroundTask(withName: "Truyền tệp") { [weak self] in self?.thoiChayNen() }
  }

  @objc private func thoiChayNen() {
    guard viecNen != .invalid else { return }
    UIApplication.shared.endBackgroundTask(viecNen)
    viecNen = .invalid
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
        name: "ios-delegate-channel",
        binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
        switch call.method {
        case "isReduceMotionEnabled":
          result(UIAccessibility.isReduceMotionEnabled)
        case "setTransferring":
          let dang = call.arguments as? Bool ?? false
          self?.dangTruyen = dang
          // Chờ 2 giây để phản hồi cuối kịp tới máy kia rồi mới cho iOS treo ứng dụng.
          if !dang {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
              guard let self = self, !self.dangTruyen else { return }
              self.thoiChayNen()
            }
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
