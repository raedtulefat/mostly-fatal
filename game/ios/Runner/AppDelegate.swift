import AVFAudio
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let cards = CardAudio()
    FlutterMethodChannel(
      name: "mostly_fatal/card_audio",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler(cards.handle)
  }
}

private final class CardAudio {
  private var players: [String: AVAudioPlayer] = [:]
  private var scheduled: [AVAudioPlayer] = []

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    do {
      switch call.method {
      case "load":
        // Honour the silent switch and leave other apps' music alone.
        try AVAudioSession.sharedInstance().setCategory(.ambient)
        for path in call.arguments as? [String] ?? [] {
          let key = FlutterDartProject.lookupKey(forAsset: path)
          guard let url = Bundle.main.url(forResource: key, withExtension: nil) else {
            throw CocoaError(.fileNoSuchFile)
          }
          let player = try AVAudioPlayer(contentsOf: url)
          player.prepareToPlay()
          players[path] = player
        }
      case "play":
        stop()
        if let now = players.values.first?.deviceCurrentTime {
          for (path, ms) in call.arguments as? [String: Int] ?? [:] {
            guard let player = players[path] else { continue }
            scheduled.append(player)
            player.currentTime = 0
            if ms == 0 {
              player.play()
            } else {
              player.play(atTime: now + Double(ms) / 1000)
            }
          }
        }
      case "stop":
        stop()
      case "dispose":
        stop()
        players.removeAll()
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    } catch {
      result(FlutterError(code: "card_audio", message: error.localizedDescription, details: nil))
    }
  }

  private func stop() {
    for player in scheduled {
      player.stop()
      player.currentTime = 0
      player.prepareToPlay()
    }
    scheduled.removeAll(keepingCapacity: true)
  }
}
