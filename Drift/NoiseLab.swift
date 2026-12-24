import SwiftUI

struct NoiseLab: View {
  @EnvironmentObject private var audio: Player
  private let colors: [Color] = [.indigo, .brown, .pink, .green, .gray, .white, .blue, .purple]
  private var colorName: String {
    let mix = audio.mix
    let indices = Mix.spectrum.indices.filter { mix.levels[Mix.spectrum[$0]] > 0 }
    if indices.isEmpty { return "Rain only" }
    if indices.count > 2 { return "Custom blend" }
    return indices.map { Mix.tracks[Mix.spectrum[$0]] }.joined(separator: " + ")
  }

  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        VStack(spacing: 14) {
          HStack {
            Text("Color").font(.headline)
            Spacer()
            Text(colorName).foregroundStyle(peach).font(.subheadline.weight(.medium))
          }
          HStack(spacing: 0) {
            ForEach(Mix.spectrum.indices, id: \.self) { i in
              let track = Mix.spectrum[i]
              Button {
                audio.edit { $0.blend(at: Double(i)) }
              } label: {
                Circle().fill(colors[i].gradient).frame(width: 21, height: 21)
                  .overlay(Circle().stroke(.white.opacity(0.3)))
                  .padding(4)
                  .overlay(
                    Circle().stroke(audio.mix.levels[track] > 0 ? .white : .clear, lineWidth: 2)
                  )
                  .frame(maxWidth: .infinity, minHeight: 44)
                  .contentShape(Rectangle())
              }
              .accessibilityLabel(Mix.tracks[track])
            }
          }
          Slider(
            value: Binding(
              get: { audio.mix.color },
              set: { value in
                audio.edit { $0.blend(at: value) }
              }), in: 0...Double(Mix.spectrum.count - 1), step: 0.01
          )
          .accessibilityLabel("Color").accessibilityValue(colorName)
          HStack {
            Text("Deep Space")
            Spacer()
            Text("Violet")
          }.font(.caption).foregroundStyle(.secondary)
        }
        .padding(18).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))

        VStack(spacing: 18) {
          control("Warmth", "sun.max", "Cool", "Warm", \.warmth)
          control("Movement", "wind", "Still", "Swelling", \.movement)
          control("Stereo width", "headphones", "Mono", "Wide", \.width)
          control("Intensity", "waveform", "Silent", "Full", \.intensity)
        }.padding(18).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))

        Button("Reset adjustments") { audio.edit { $0.lab = Lab() } }
          .buttonStyle(.bordered).buttonBorderShape(.capsule)
        Text(
          "Color blends neighboring sounds and keeps your rain layer. Tap the heart on the player to save your settings."
        )
        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
      }.padding(20)
    }.background(
      LinearGradient(
        colors: [Color.indigo.opacity(0.22), night], startPoint: .top, endPoint: .bottom))
  }

  private func control(
    _ title: String, _ icon: String, _ low: String, _ high: String,
    _ key: WritableKeyPath<Lab, Double>
  ) -> some View {
    let binding = Binding(
      get: { audio.mix.lab[keyPath: key] },
      set: { value in
        audio.edit { $0.lab[keyPath: key] = value }
      })
    return VStack(spacing: 3) {
      HStack {
        Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
        Spacer()
        Text(binding.wrappedValue, format: .percent.precision(.fractionLength(0))).monospacedDigit()
          .foregroundStyle(peach)
      }
      Slider(value: binding, in: 0...1, step: 0.01).accessibilityLabel(title)
      HStack {
        Text(low)
        Spacer()
        Text(high)
      }.font(.caption).foregroundStyle(.secondary)
    }
  }
}
