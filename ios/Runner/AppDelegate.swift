import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// ProMotion + UIScene 환경에서 implicit engine race(SIGSEGV)를 피하기 위해
  /// 엔진을 명시적으로 생성·실행한다.
  let flutterEngine = FlutterEngine(name: "tripstory")

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    flutterEngine.run()
    GeneratedPluginRegistrant.register(with: flutterEngine)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
