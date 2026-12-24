import Foundation

let old = try JSONDecoder().decode(
  Mix.self, from: Data(#"{"name":"Old","levels":[0.5,0,0,0.2]}"#.utf8))
precondition(old.levels == [0.5, 0, 0, 0.2, 0, 0, 0, 0, 0] && old.lab == Lab())
var blend = old
blend.blend(at: 2.5)
precondition(blend.levels[3] == 0.2 && blend.color == 2.5)
blend.lab = Lab(warmth: 0.7, movement: 0.3, width: 0, intensity: 0.6)
let restored = try JSONDecoder().decode(Mix.self, from: JSONEncoder().encode(blend))
precondition(blend == restored && !blend.matches(old))

func measure(_ mix: Mix) -> (rms: Double, brightness: Double) {
  var synth = Synth()
  synth.left = NoiseChannel(seed: 123)
  synth.right = NoiseChannel(seed: 456)
  synth.target = mix.parameters(gain: 1)
  var power = 0.0
  var change = 0.0
  var last = 0.0
  for _ in 0..<240000 {
    let (l, r) = synth.next(0, 0)
    precondition(abs(l) < 0.95 && abs(r) < 0.95)
    if mix.lab.width == 0 { precondition(l == r) }
    let x = Double(l)
    power += x * x
    change += (x - last) * (x - last)
    last = x
  }
  return (sqrt(power / 240000), change / max(1e-9, power))
}
var scores = [String: Double]()
for index in Mix.tracks.indices where index != 3 {
  var mix = Mix(name: Mix.tracks[index], levels: Array(repeating: 0, count: Mix.tracks.count))
  mix.levels[index] = 1
  let metrics = measure(mix)
  print(mix.name, metrics)
  precondition((0.02...0.13).contains(metrics.rms))
  scores[mix.name] = metrics.brightness
}
let order = ["Deep Space", "Brown", "Pink", "White", "Blue", "Violet"].map { scores[$0]! }
precondition(order == order.sorted())
precondition(measure(blend).rms > 0)
blend.lab.intensity = 0
precondition(measure(blend).rms == 0)
