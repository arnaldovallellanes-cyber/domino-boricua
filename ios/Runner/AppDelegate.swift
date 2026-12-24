import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var players: [String: AVAudioPlayer] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    try? AVAudioSession.sharedInstance().setActive(true)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DominoSfxPlugin") {
      let channel = FlutterMethodChannel(
        name: "com.dominopr/sfx",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        switch call.method {
        case "preload":
          if let args = call.arguments as? [String: Any],
             let assets = args["assets"] as? [String] {
            for asset in assets {
              _ = self.loadPlayer(asset: asset, registrar: registrar)
            }
          }
          result(nil)
        case "play":
          if let args = call.arguments as? [String: Any],
             let asset = args["asset"] as? String {
            let vol = Float((args["volume"] as? Double) ?? 1.0)
            let rate = Float((args["rate"] as? Double) ?? 1.0)
            if let player = self.loadPlayer(asset: asset, registrar: registrar) {
              player.volume = vol
              player.rate = max(0.5, min(2.0, rate))
              player.currentTime = 0
              player.play()
            }
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  private func loadPlayer(asset: String, registrar: FlutterPluginRegistrar) -> AVAudioPlayer? {
    if let existing = players[asset] {
      return existing
    }
    let key = registrar.lookupKey(forAsset: asset)
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else {
      return nil
    }
    let url = URL(fileURLWithPath: path)
    guard let player = try? AVAudioPlayer(contentsOf: url) else {
      return nil
    }
    player.enableRate = true
    player.prepareToPlay()
    players[asset] = player
    return player
  }
}
