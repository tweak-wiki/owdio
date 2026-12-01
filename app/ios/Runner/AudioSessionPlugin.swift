import AVFoundation
import Flutter

/// Owns the app-wide AVAudioSession for headset-mic metering.
///
/// Applies playAndRecord + voiceChat (the HFP headset-mic path) and
/// forwards input-route changes to Dart over the route event channel.
public class AudioSessionPlugin: NSObject, FlutterPlugin {
  private static let channel = "wiki.tweak.owdio/audio_session"
  private static let routeChannel = "wiki.tweak.owdio/audio_session/route"
  private var routeSink: FlutterEventSink?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = AudioSessionPlugin()
    let methods = FlutterMethodChannel(name: channel, binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: methods)
    let routes = FlutterEventChannel(name: routeChannel, binaryMessenger: registrar.messenger())
    routes.setStreamHandler(instance)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "configure", "reassert":
      do {
        try applyConfiguration()
        result(nil)
      } catch {
        result(FlutterError(code: "audio_session", message: error.localizedDescription, details: nil))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func applyConfiguration() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(
      .playAndRecord,
      mode: .voiceChat,
      options: [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
    )
    try session.setActive(true)
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(routeChanged(_:)),
      name: AVAudioSession.routeChangeNotification,
      object: session
    )
  }

  @objc private func routeChanged(_ note: Notification) {
    let input = AVAudioSession.sharedInstance().currentRoute.inputs.first
    routeSink?(input?.portType.rawValue ?? "")
  }
}

extension AudioSessionPlugin: FlutterStreamHandler {
  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    routeSink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    routeSink = nil
    return nil
  }
}
