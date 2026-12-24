import AVFoundation
import Flutter
import PhotosUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PHPickerViewControllerDelegate {
  private var players: [String: AVAudioPlayer] = [:]
  private let prefsKey = "capicu_pr_theme_json"
  private var pendingPhotoResult: FlutterResult?
  private var pendingPhotoTarget: String = "table_bg"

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
      let sfxChannel = FlutterMethodChannel(
        name: "com.dominopr/sfx",
        binaryMessenger: registrar.messenger()
      )
      sfxChannel.setMethodCallHandler { [weak self] call, result in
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

      let customChannel = FlutterMethodChannel(
        name: "com.dominopr/customization",
        binaryMessenger: registrar.messenger()
      )
      customChannel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        switch call.method {
        case "loadPrefs":
          result(UserDefaults.standard.string(forKey: self.prefsKey))
        case "savePrefs":
          if let args = call.arguments as? [String: Any],
             let json = args["json"] as? String {
            UserDefaults.standard.set(json, forKey: self.prefsKey)
          }
          result(nil)
        case "pickPhoto":
          let args = call.arguments as? [String: Any]
          let target = (args?["target"] as? String) ?? "table_bg"
          self.presentPhotoPicker(target: target, result: result)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  private func presentPhotoPicker(target: String, result: @escaping FlutterResult) {
    if pendingPhotoResult != nil {
      result(FlutterError(code: "BUSY", message: "Selector de fotos ya abierto", details: nil))
      return
    }
    guard let rootVC = topViewController() else {
      result(FlutterError(code: "NO_VC", message: "No se encontró vista activa", details: nil))
      return
    }
    pendingPhotoTarget = target
    pendingPhotoResult = result

    var config = PHPickerConfiguration()
    config.filter = .images
    config.selectionLimit = 1
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    rootVC.present(picker, animated: true)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let pending = pendingPhotoResult else { return }
    pendingPhotoResult = nil

    guard let provider = results.first?.itemProvider,
          provider.canLoadObject(ofClass: UIImage.self) else {
      pending(nil)
      return
    }

    let target = pendingPhotoTarget
    provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
      guard let self = self, let image = object as? UIImage else {
        DispatchQueue.main.async { pending(nil) }
        return
      }
      let savedPath = self.saveScaledImage(image, target: target)
      DispatchQueue.main.async { pending(savedPath) }
    }
  }

  private func saveScaledImage(_ image: UIImage, target: String) -> String? {
    let maxDim: CGFloat = 1440
    let size = image.size
    let largest = max(size.width, size.height)
    let scaledImage: UIImage
    if largest > maxDim {
      let scale = maxDim / largest
      let newSize = CGSize(width: size.width * scale, height: size.height * scale)
      UIGraphicsBeginImageContextWithOptions(newSize, true, 1.0)
      image.draw(in: CGRect(origin: .zero, size: newSize))
      scaledImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
      UIGraphicsEndImageContext()
    } else {
      scaledImage = image
    }

    guard let jpegData = scaledImage.jpegData(compressionQuality: 0.88),
          let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
      return nil
    }
    let dir = docs.appendingPathComponent("themes", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

    if let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
      for file in files where file.lastPathComponent.hasPrefix("\(target)_") {
        try? FileManager.default.removeItem(at: file)
      }
    }

    let filename = "\(target)_\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
    let outUrl = dir.appendingPathComponent(filename)
    do {
      try jpegData.write(to: outUrl, options: .atomic)
      return outUrl.path
    } catch {
      return nil
    }
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var vc = scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow })?.rootViewController
    while let presented = vc?.presentedViewController {
      vc = presented
    }
    return vc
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
