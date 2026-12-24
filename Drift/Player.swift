import AVFoundation
import MediaPlayer
import SwiftUI

@MainActor final class Player: NSObject, ObservableObject {
  static let tracks = Mix.tracks
  static let presets = tracks.indices.map { i in
    Mix(
      name: tracks[i] + (i == 3 || i == 8 ? "" : " Noise"),
      levels: tracks.indices.map { $0 == i ? 1 : 0 })
  }
  @Published private(set) var playing = false
  @Published private(set) var mix = presets[0] {
    didSet {
      save(mix, "current")
      applyLevels()
      if playing { nowPlaying() }
    }
  }
  @Published private(set) var saved = [Mix]() {
    didSet { save(saved, "saved") }
  }
  @Published var volume = 0.5 {
    didSet {
      UserDefaults.standard.set(volume, forKey: "gain")
      applyLevels()
    }
  }
  @Published private(set) var mixesWithOthers = false
  @Published var error: String?
  @Published private(set) var remaining: Int?
  @Published private(set) var duration = 0
  private var deadline: Date?
  private var clock: Timer?
  private var stopWork: Task<Void, Never>?
  private var resumeAfterCall = false
  private let session = AVAudioSession.sharedInstance()
  private var engine: NoiseEngine?
  var selected: Int? { Self.presets.firstIndex { $0.matches(mix) } }
  var favorite: Bool { saved.contains { $0.matches(mix) } }

  override init() {
    super.init()
    let defaults = UserDefaults.standard
    if let data = defaults.data(forKey: "saved"),
      let value = try? JSONDecoder().decode([Mix].self, from: data)
    {
      saved = value.filter { $0.levels.count == Self.tracks.count }
    }
    if let data = defaults.data(forKey: "current"),
      let value = try? JSONDecoder().decode(Mix.self, from: data),
      value.levels.count == Self.tracks.count
    {
      mix = value
    }
    mixesWithOthers = defaults.bool(forKey: "mixesWithOthers")
    volume = defaults.object(forKey: "gain") as? Double ?? 0.5
    let nc = NotificationCenter.default
    nc.addObserver(
      self, selector: #selector(interrupted), name: AVAudioSession.interruptionNotification,
      object: session)
    nc.addObserver(
      self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification,
      object: session)
    nc.addObserver(
      self, selector: #selector(reset), name: AVAudioSession.mediaServicesWereResetNotification,
      object: nil)
    nc.addObserver(
      self, selector: #selector(configurationChanged), name: .AVAudioEngineConfigurationChange,
      object: nil)
    let remote = MPRemoteCommandCenter.shared()
    remote.playCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.start() }
      return .success
    }
    remote.pauseCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.pause() }
      return .success
    }
    remote.togglePlayPauseCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.toggle() }
      return .success
    }
    remote.nextTrackCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.step(1) }
      return .success
    }
    remote.previousTrackCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.step(-1) }
      return .success
    }
  }

  private func save<T: Encodable>(_ value: T, _ key: String) {
    UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
  }

  func select(_ value: Mix) { mix = value }
  func step(_ direction: Int) {
    let count = Self.presets.count
    select(Self.presets[((selected ?? (direction > 0 ? -1 : 0)) + direction + count) % count])
  }
  func setLevel(_ i: Int, _ amount: Double) {
    var levels = mix.levels
    levels[i] = amount
    guard levels.contains(where: { $0 > 0 }) else { return }
    edit { $0.levels = levels }
  }

  func edit(_ change: (inout Mix) -> Void) {
    var next = mix
    change(&next)
    next.name = "Custom Mix"
    mix = (Self.presets + saved).first { $0.matches(next) } ?? next
  }

  func remove(_ value: Mix) {
    saved.removeAll { $0 == value }
    if mix == value, selected == nil { mix.name = "Custom Mix" }
  }
  func bookmark(_ name: String) {
    if let existing = saved.first(where: { $0.matches(mix) }) {
      remove(existing)
      return
    }
    var copy = mix
    if selected == nil { copy.name = name.trimmingCharacters(in: .whitespacesAndNewlines) }
    if copy.name.isEmpty || saved.contains(where: { $0.name == copy.name })
      || (selected == nil && Self.presets.contains(where: { $0.name == copy.name }))
    {
      error = "Choose a unique name for your mix."
      return
    }
    saved.append(copy)
    mix = copy
  }

  private func configureSession(mixing: Bool) throws {
    try session.setCategory(.playback, mode: .default, options: mixing ? [.mixWithOthers] : [])
  }

  func setMixing(_ enabled: Bool) {
    guard enabled != mixesWithOthers else { return }
    do {
      if playing { try configureSession(mixing: enabled) }
      mixesWithOthers = enabled
      UserDefaults.standard.set(enabled, forKey: "mixesWithOthers")
      if enabled {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
      } else if playing {
        nowPlaying()
      }
    } catch {
      self.error = "Couldn’t change audio mixing. Pause Drift and try again."
    }
  }

  func toggle() { playing ? pause() : start() }
  private func start() {
    guard !playing else { return }
    stopWork?.cancel()
    do {
      try configureSession(mixing: mixesWithOthers)
      try session.setActive(true)
      if engine == nil { engine = try NoiseEngine() }
      try engine?.start()
      playing = true
      armTimer()
      applyLevels(fade: 0.5)
      nowPlaying()
    } catch {
      finish()
      self.error = "Playback couldn’t start. Check your audio output and try again."
    }
  }
  private func pause(immediate: Bool = false) {
    resumeAfterCall = false
    guard playing else { return }
    playing = false
    clock?.invalidate()
    deadline = nil
    nowPlaying()
    if immediate {
      finish()
      return
    }
    engine?.update(mix, gain: 0, fade: 0.23)
    stopWork = Task {
      try? await Task.sleep(for: .milliseconds(270))
      if !Task.isCancelled { finish() }
    }
  }
  private func finish() {
    engine?.stop()
    engine = nil
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
  }
  private func applyLevels(fade: Double = 0.12) {
    guard playing else { return }
    let envelope = min(1, Double(remaining ?? 30) / 30)
    engine?.update(mix, gain: volume * envelope, fade: fade)
  }
  @objc nonisolated private func configurationChanged() {
    Task { @MainActor in
      guard playing else { return }
      do { try engine?.start() } catch { pause(immediate: true) }
    }
  }
  private func nowPlaying() {
    guard !mixesWithOthers else { return }
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [
      MPMediaItemPropertyTitle: mix.name, MPMediaItemPropertyArtist: "Drift · Schneewolf Labs",
      MPNowPlayingInfoPropertyIsLiveStream: true,
      MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
    ]
  }
  func timer(minutes: Int) {
    duration = minutes
    remaining = minutes > 0 ? minutes * 60 : nil
    armTimer()
    applyLevels()
  }
  private func armTimer() {
    clock?.invalidate()
    guard playing, let remaining else {
      deadline = nil
      return
    }
    deadline = Date().addingTimeInterval(Double(remaining))
    clock = Timer.scheduledTimer(
      timeInterval: 1, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
  }
  @objc private func tick() {
    guard let deadline else { return }
    let seconds = Int(ceil(deadline.timeIntervalSinceNow))
    if seconds <= 0 {
      pause()
      timer(minutes: 0)
    } else {
      remaining = seconds
      if seconds <= 30 { applyLevels(fade: 0.95) }
    }
  }
  @objc nonisolated private func interrupted(_ note: Notification) {
    let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
    let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
    Task { @MainActor in
      if type == AVAudioSession.InterruptionType.began.rawValue {
        let active = playing
        pause(immediate: true)
        resumeAfterCall = active
      } else if resumeAfterCall {
        resumeAfterCall = false
        if AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume) { start() }
      }
    }
  }
  @objc nonisolated private func routeChanged(_ note: Notification) {
    if note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
      == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
    {
      Task { @MainActor in pause(immediate: true) }
    }
  }
  @objc nonisolated private func reset() {
    Task { @MainActor in
      pause(immediate: true)
      engine = nil
    }
  }
}
