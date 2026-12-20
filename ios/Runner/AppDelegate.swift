import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, AVAudioPlayerDelegate {
  private var soundChannel: FlutterMethodChannel?
  private var adhanChannel: FlutterMethodChannel?
  private var player: AVAudioPlayer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // لازم لظهور الإشعار والتطبيق مفتوح، ولوصول الضغط عليه إلى flutter_local_notifications.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    setUpChannels(engineBridge.applicationRegistrar.messenger())
  }

  /// نفس أسماء القنوات المستخدمة في MainActivity.kt على أندرويد.
  private func setUpChannels(_ messenger: FlutterBinaryMessenger) {
    let sound = FlutterMethodChannel(name: "app.munadi/sound", binaryMessenger: messenger)
    sound.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(false) }
      let args = call.arguments as? [String: Any]
      let volume = (args?["volume"] as? NSNumber)?.floatValue ?? 1
      switch call.method {
      case "playRaw":
        result(self.play(name: args?["name"] as? String ?? "", volume: volume))
      case "setVolume":
        self.player?.volume = volume
        result(true)
      case "stop":
        self.stopPlayer()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    soundChannel = sound

    let adhan = FlutterMethodChannel(name: "app.munadi/adhan", binaryMessenger: messenger)
    adhan.setMethodCallHandler { call, result in
      switch call.method {
      case "getLocalTimeZone":
        NSTimeZone.resetSystemTimeZone()
        result(TimeZone.current.identifier)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    adhanChannel = adhan
  }

  /// يشغّل الأذان كاملاً من مجلد raw (نسخة mp3 المشتركة مع أندرويد).
  private func play(name: String, volume: Float) -> Bool {
    stopPlayer()
    guard !name.isEmpty,
      let url = Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: "raw")
    else { return false }
    do {
      // playback: يُسمع حتى لو كان زر الصامت مفعّلاً، لأن المستخدم ضغط «تشغيل» بنفسه.
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
      try AVAudioSession.sharedInstance().setActive(true)
      let newPlayer = try AVAudioPlayer(contentsOf: url)
      newPlayer.delegate = self
      newPlayer.volume = volume
      player = newPlayer
      return newPlayer.play()
    } catch {
      player = nil
      return false
    }
  }

  private func stopPlayer() {
    guard let current = player else { return }
    player = nil
    current.delegate = nil
    current.stop()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  func audioPlayerDidFinishPlaying(_ finished: AVAudioPlayer, successfully flag: Bool) {
    guard finished === player else { return }
    stopPlayer()
    soundChannel?.invokeMethod("completed", arguments: nil)
  }
}
