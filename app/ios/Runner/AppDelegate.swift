import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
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
  /// Màn tiến trình giữ màn hình sáng trong lúc truyền, nên dùng luôn cờ đó.
  @objc private func xinChayNen() {
    let app = UIApplication.shared
    guard app.isIdleTimerDisabled, viecNen == .invalid else { return }
    viecNen = app.beginBackgroundTask(withName: "Truyền tệp") { [weak self] in self?.thoiChayNen() }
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
    channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
        if call.method == "isReduceMotionEnabled" {
          result(UIAccessibility.isReduceMotionEnabled)
        } else {
          result(FlutterMethodNotImplemented)
        }
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
