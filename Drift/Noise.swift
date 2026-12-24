import Foundation

struct Lab: Codable, Equatable {
  var warmth = 0.5
  var movement = 0.0
  var width = 1.0
  var intensity = 1.0
}

struct Mix: Codable, Identifiable, Equatable {
  // Keep the first four indices stable for builds 1 and 2.
  static let tracks = [
    "White", "Pink", "Brown", "Rain", "Green", "Blue", "Violet", "Grey", "Deep Space",
  ]
  static let spectrum = [8, 2, 1, 4, 7, 0, 5, 6]
  var name: String
  var levels: [Double]
  var lab = Lab()
  var id: String { name }
  func matches(_ other: Mix) -> Bool { levels == other.levels && lab == other.lab }

  init(name: String, levels: [Double], lab: Lab = Lab()) {
    self.name = name
    self.levels = levels
    self.lab = lab
  }

  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    name = try c.decode(String.self, forKey: .name)
    levels = try c.decode([Double].self, forKey: .levels)
    if levels.count == 4 { levels += Array(repeating: 0, count: Self.tracks.count - 4) }
    lab = try c.decodeIfPresent(Lab.self, forKey: .lab) ?? Lab()
  }

  var color: Double {
    var center = 0.0
    var weight = 0.0
    for (i, track) in Self.spectrum.enumerated() {
      center += Double(i) * levels[track]
      weight += levels[track]
    }
    return weight > 0 ? center / weight : 5
  }

  mutating func blend(at position: Double) {
    let x = min(max(0, position), Double(Self.spectrum.count - 1))
    let amount = Self.spectrum.reduce(0.0) { $0 + levels[$1] }
    for (i, track) in Self.spectrum.enumerated() {
      levels[track] = min(1, amount > 0 ? amount : 1) * max(0, 1 - abs(x - Double(i)))
    }
  }

  func parameters(gain: Double) -> SIMD16<Float> {
    var p = SIMD16<Float>.zero
    let scale = gain * lab.intensity / max(1, levels.reduce(0, +))
    for i in Self.tracks.indices { p[i] = Float(levels[i] * scale) }
    p[9] = Float(2 * lab.warmth - 1)
    p[10] = Float(lab.movement)
    p[11] = Float(lab.width)
    return p
  }
}

// Fixed 48 kHz synthesis. All mutable filter state belongs to the render thread.
struct NoiseChannel {
  var seed: UInt64
  private var slow: Float = 0, low: Float = 0, mid: Float = 0, high: Float = 0
  private var rumble: Float = 0, dc: Float = 0, warmth: Float = 0
  private var lastWhite: Float = 0, lastPink: Float = 0

  init(seed: UInt64) { self.seed = max(1, seed) }

  @inline(__always) mutating func random() -> Float {
    seed ^= seed >> 12
    seed ^= seed << 25
    seed ^= seed >> 27
    return Float((seed &* 2_685_821_657_736_338_717) >> 40) / 8_388_608 - 1
  }

  @inline(__always) mutating func sample(_ p: SIMD16<Float>, rain: Float) -> Float {
    let w = random()
    // Log-spaced poles approximate a 3 dB/octave rolloff. Differencing
    // raises the slope by 6 dB/octave for blue and violet.
    slow += 0.004 * (w - slow)
    low += 0.02 * (w - low)
    mid += 0.095 * (w - mid)
    high += 0.43 * (w - high)
    dc += 0.0025 * (slow - dc)
    rumble += 0.012 * (slow - rumble)
    let pink = (slow - dc) * 0.9 + low * 0.4 + mid * 0.18 + high * 0.08 + w * 0.045
    let blue = pink - lastPink
    let violet = w - lastWhite
    lastWhite = w
    lastPink = pink
    let green = mid - low
    let grey = (slow - dc) * 2.2 + w * 0.07 + violet * 0.025
    var out = w * 0.092 * p[0] + pink * 0.78 * p[1] + (slow - dc) * 4.7 * p[2]
    out += rain * p[3] + green * 0.82 * p[4] + blue * 0.49 * p[5]
    out += violet * 0.057 * p[6] + grey * 0.95 * p[7] + (rumble - dc) * 6.5 * p[8]
    warmth += 0.13 * (out - warmth)
    return out + p[9] * (warmth * 1.12 - out * 0.78)
  }
}

struct Synth {
  var left = NoiseChannel(seed: .random(in: 1...UInt64.max))
  var right = NoiseChannel(seed: .random(in: 1...UInt64.max))
  var current = SIMD16<Float>.zero
  var target = SIMD16<Float>.zero
  var smoothing: Float = 0.001
  private var motion: Float = 0, destination: Float = 0
  private var remaining = 0

  @inline(__always) mutating func next(_ rainL: Float, _ rainR: Float) -> (Float, Float) {
    current += (target - current) * smoothing
    if remaining == 0 {
      remaining = 96000 + Int(abs(left.random()) * 144000)
      destination = abs(right.random())
    }
    remaining -= 1
    motion += (destination - motion) * 0.000022
    let l = left.sample(current, rain: rainL)
    let r = right.sample(current, rain: rainR)
    let gain = 1 - current[10] * motion * 0.65
    let center = (l + r) * 0.5
    let side = (l - r) * 0.5 * current[11]
    return (
      min(0.95, max(-0.95, (center + side) * gain)), min(0.95, max(-0.95, (center - side) * gain))
    )
  }
}
