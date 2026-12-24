import AVFoundation
import os

final class NoiseEngine {
  private let engine = AVAudioEngine()
  private struct Target {
    var parameters = SIMD16<Float>.zero
    var smoothing: Float = 0.001
  }
  private let settings = OSAllocatedUnfairLock(initialState: Target())

  init() throws {
    guard let url = Bundle.main.url(forResource: "Rain", withExtension: "wav") else {
      throw CocoaError(.fileNoSuchFile)
    }
    let file = try AVAudioFile(forReading: url)
    let format = file.processingFormat
    guard format.channelCount == 2, format.sampleRate == 48000,
      let rain = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length))
    else { throw CocoaError(.fileReadCorruptFile) }
    try file.read(into: rain)
    guard let samples = rain.floatChannelData, rain.frameLength > 0 else {
      throw CocoaError(.fileReadCorruptFile)
    }
    let length = Int(rain.frameLength)
    var offset = 0
    var synth = Synth()
    let node = AVAudioSourceNode(format: format) { [settings, rain] _, _, count, list in
      // Never block the render thread if the UI is publishing a new target.
      if let next = settings.withLockIfAvailable({ $0 }) {
        synth.target = next.parameters
        synth.smoothing = next.smoothing
      }
      let buffers = UnsafeMutableAudioBufferListPointer(list)
      let l = buffers[0].mData!.assumingMemoryBound(to: Float.self)
      let r = buffers[1].mData!.assumingMemoryBound(to: Float.self)
      for i in 0..<Int(count) {
        (l[i], r[i]) = synth.next(samples[0][offset], samples[1][offset])
        offset += 1
        if offset == length { offset = 0 }
      }
      withExtendedLifetime(rain) {}
      return noErr
    }
    engine.attach(node)
    engine.connect(node, to: engine.mainMixerNode, format: format)
  }
  func start() throws { if !engine.isRunning { try engine.start() } }
  func update(_ mix: Mix, gain: Double, fade: Double) {
    let value = Target(parameters: mix.parameters(gain: gain), smoothing: Float(6 / (48000 * fade)))
    settings.withLock { $0 = value }
  }
  func stop() { engine.stop() }
}
