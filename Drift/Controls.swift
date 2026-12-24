import SwiftUI

struct Controls: View {
  @EnvironmentObject var audio: Player
  @Environment(\.dismiss) var dismiss
  let panel: Panel
  @State private var minutes = 30
  var body: some View {
    NavigationStack {
      Group {
        if panel == .lab {
          NoiseLab()
        } else {
          List {
            switch panel {
            case .lab: EmptyView()
            case .mixer:
              Section {
                ForEach(Player.tracks.indices, id: \.self) { i in
                  HStack {
                    Button {
                      audio.select(Player.presets[i])
                    } label: {
                      Label(Player.tracks[i], systemImage: symbols[i]).lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(audio.selected == i ? peach : .white)
                    }.buttonStyle(.borderless).frame(width: 126, alignment: .leading)
                    Slider(
                      value: Binding(get: { audio.mix.levels[i] }, set: { audio.setLevel(i, $0) }),
                      in: 0...1, step: 0.01
                    )
                    .accessibilityLabel(Player.tracks[i] + " level")
                  }
                }
              } footer: {
                Text(
                  "Tap a name to solo it. Blend sounds with the sliders, then tap the heart on the player to save."
                )
              }
            case .saved:
              if audio.saved.isEmpty {
                ContentUnavailableView(
                  "No saved sounds", systemImage: "heart",
                  description: Text("Tap the heart next to a sound or mix to keep it here.")
                ).listRowBackground(Color.clear)
              } else {
                ForEach(audio.saved) { value in
                  Button {
                    audio.select(value)
                    dismiss()
                  } label: {
                    HStack {
                      Label(value.name, systemImage: "heart.fill")
                      Spacer()
                      if value == audio.mix { Image(systemName: "checkmark") }
                    }
                  }
                  .swipeActions { Button("Delete", role: .destructive) { audio.remove(value) } }
                }
              }
            case .timer:
              Section {
                HStack {
                  ForEach([15, 30, 60, 90], id: \.self) { t in
                    Button("\(t)m") { minutes = t }
                      .buttonStyle(.bordered).frame(maxWidth: .infinity)
                      .tint(t == minutes ? peach : .white)
                  }
                }
                Stepper("\(minutes) minutes", value: $minutes, in: 1...720)
                Button(audio.remaining == nil ? "Set timer" : "Restart timer") {
                  audio.timer(minutes: minutes)
                  dismiss()
                }
                if audio.remaining != nil {
                  Button("Cancel timer", role: .destructive) {
                    audio.timer(minutes: 0)
                    dismiss()
                  }
                }
              } footer: {
                Text(
                  "The timer counts down while audio plays and fades out over the last 30 seconds.")
              }
              .onAppear { if audio.duration > 0 { minutes = audio.duration } }
            case .settings:
              Section {
                Toggle(
                  "Mix with other audio",
                  isOn: Binding(
                    get: { audio.mixesWithOthers },
                    set: {
                      audio.error = nil
                      audio.setMixing($0)
                    }
                  )
                )
                .accessibilityIdentifier("mixWithOthers")
                if let error = audio.error {
                  Text(error).foregroundStyle(.red)
                }
              } footer: {
                Text(
                  "Keep music or podcasts playing alongside Drift. Use Drift’s volume slider to balance the two. Lock Screen controls stay with the other app."
                )
              }
              Section {
                Label("Drift · White Noise", systemImage: "waveform")
                Text("Made by Schneewolf Labs").foregroundStyle(.secondary)
                Text(
                  "Free and offline. No ads, tracking, or accounts. Your mixes stay on this device."
                )
              }
              Section("Listening") {
                Text(
                  "Tap the moon to turn the screen black. Tap anywhere to wake it. Swipe across the landscape to change sounds. Playback continues when you lock your phone. Start at a low volume and adjust for comfort."
                )
              }
            }
          }
        }
      }
      .navigationTitle(panel.rawValue).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          if panel == .mixer || panel == .lab {
            Button {
              audio.toggle()
            } label: {
              Image(systemName: audio.playing ? "pause.fill" : "play.fill")
            }
            .accessibilityLabel(audio.playing ? "Pause" : "Play")
          }
        }
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }.tint(peach)
  }
}
