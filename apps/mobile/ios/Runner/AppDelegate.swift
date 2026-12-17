import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets flutter_local_notifications show reminders while the app is open
    // and route taps back to Dart.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // Background health sync (M25). The id must match Info.plist's
    // BGTaskSchedulerPermittedIdentifiers and backgroundSyncTask in Dart.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "com.dneco.bolofit.health-sync", earliestBeginInSeconds: 3600)
    // UIScene app: handlers must be registered before launch finishes.
    WorkmanagerPlugin.registerLaunchHandlers()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IncomingFilePlugin") {
      IncomingFilePlugin.register(with: registrar)
    }
  }
}

/// A lab PDF opened in the app ("Open in", Share sheet from Mail, WhatsApp or Files).
/// iOS hands us a copy in Documents/Inbox; it is moved to the temp folder for Dart
/// to read on the phone (never uploaded) and held until Dart takes it.
final class IncomingFilePlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  static let shared = IncomingFilePlugin()

  private var channel: FlutterMethodChannel?
  private var pending: String?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.dneco.bolofit/incoming_file", binaryMessenger: registrar.messenger())
    shared.channel = channel
    registrar.addMethodCallDelegate(shared, channel: channel)
    registrar.addSceneDelegate(shared)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "take":
      result(pending)
      pending = nil
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // Cold start: the app was launched to open the file.
  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    if let url = connectionOptions?.urlContexts.first?.url { _ = receive(url) }
    return false
  }

  // App already running.
  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    guard let url = URLContexts.first?.url, receive(url) else { return false }
    channel?.invokeMethod("opened", arguments: nil)
    return true
  }

  private func receive(_ url: URL) -> Bool {
    guard url.isFileURL, url.pathExtension.lowercased() == "pdf" else { return false }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let fm = FileManager.default
    let dest = fm.temporaryDirectory.appendingPathComponent("incoming-report-\(UUID().uuidString).pdf")
    do {
      try fm.copyItem(at: url, to: dest)
    } catch {
      return false
    }
    // Don't keep iOS's Inbox copy around.
    if url.path.contains("/Documents/Inbox/") { try? fm.removeItem(at: url) }
    if let old = pending { try? fm.removeItem(atPath: old) }
    pending = dest.path
    return true
  }
}
