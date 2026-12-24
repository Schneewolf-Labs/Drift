import SwiftUI

@main struct DriftApp: App {
  @StateObject private var audio = Player()
  var body: some Scene {
    WindowGroup {
      Home().environmentObject(audio).preferredColorScheme(.dark)
    }
  }
}

let peach = Color(red: 1, green: 0.83, blue: 0.68)
let night = Color(red: 0.038, green: 0.053, blue: 0.119)
let symbols = [
  "waveform", "cloud.fill", "mountain.2.fill", "cloud.rain.fill", "leaf.fill", "water.waves",
  "sparkles", "cloud.fog.fill", "moon.stars.fill",
]
enum Panel: String, Identifiable, CaseIterable {
  case lab = "Noise Lab"
  case mixer = "Mixer"
  case timer = "Sleep timer"
  case saved = "Saved"
  case settings = "Settings"
  var id: String { rawValue }
  var icon: String {
    switch self {
    case .lab: "waveform.path"
    case .mixer: "slider.horizontal.3"
    case .timer: "moon.zzz"
    case .saved: "heart"
    case .settings: "gearshape"
    }
  }
}

struct Home: View {
  @EnvironmentObject var audio: Player
  @State private var panel: Panel?
  @State private var sleeping = false
  @State private var naming = false
  var body: some View {
    GeometryReader { g in
      let compact = g.size.height < 680
      VStack(spacing: 0) {
        HStack(spacing: 8) {
          Image(systemName: "waveform").foregroundStyle(peach)
          Text("Drift").font(.system(size: 25, weight: .semibold, design: .rounded))
          Spacer()
          Button {
            sleeping = true
          } label: {
            Image(systemName: "moon").frame(width: 44, height: 44)
          }.accessibilityLabel("OLED sleep mode")
          Button {
            panel = .settings
          } label: {
            Image(systemName: "gearshape").frame(width: 44, height: 44)
          }.accessibilityLabel("Settings")
        }
        .font(.title2).padding(.leading, 25).padding(.trailing, 14).padding(.top, 6)
        Spacer()
        VStack(spacing: compact ? 10 : 18) {
          HStack(spacing: 4) {
            Color.clear.frame(width: 44, height: 1)
            Text(audio.mix.name).lineLimit(1).minimumScaleFactor(0.5)
              .font(.system(size: compact ? 32 : 39, weight: .medium, design: .rounded))
            Button {
              if audio.favorite || audio.selected != nil {
                audio.bookmark("")
              } else {
                naming = true
              }
            } label: {
              Image(systemName: audio.favorite ? "heart.fill" : "heart")
                .foregroundStyle(audio.favorite ? peach : .white).font(.title3)
                .frame(width: 44, height: 44)
            }.accessibilityLabel(audio.favorite ? "Remove from saved" : "Save sound")
          }
          HStack(spacing: 7) {
            ForEach(0..<(Player.tracks.count + (audio.selected == nil ? 1 : 0)), id: \.self) { i in
              let active = (audio.selected ?? Player.tracks.count) == i
              Capsule().fill(active ? peach : .white.opacity(0.35))
                .frame(width: active ? 19 : 6, height: 6)
            }
          }.accessibilityHidden(true)
          HStack(spacing: compact ? 30 : 40) {
            skip(-1)
            Button {
              audio.toggle()
            } label: {
              Image(systemName: audio.playing ? "pause.fill" : "play.fill")
                .font(.system(size: compact ? 28 : 32, weight: .medium))
                .offset(x: audio.playing ? 0 : 2)
                .foregroundStyle(night)
                .frame(width: compact ? 74 : 88, height: compact ? 74 : 88)
                .background(peach.gradient, in: Circle())
                .shadow(color: peach.opacity(0.18), radius: 20)
            }.accessibilityLabel(audio.playing ? "Pause" : "Play")
            skip(1)
          }.padding(.vertical, compact ? 4 : 9)
          HStack(spacing: 14) {
            Image(systemName: "speaker.fill")
            Slider(value: $audio.volume).tint(peach).accessibilityLabel("Playback volume")
            Image(systemName: "speaker.wave.3.fill")
          }.foregroundStyle(.white.opacity(0.8)).padding(.horizontal, 18)
          HStack(spacing: 0) {
            ForEach([Panel.mixer, .lab, .timer, .saved]) { item in
              Button {
                panel = item
              } label: {
                VStack(spacing: 7) {
                  Image(systemName: item.icon).font(.system(size: 21)).frame(height: 24)
                  Text(label(item)).font(.subheadline.weight(.medium)).lineLimit(1)
                    .minimumScaleFactor(0.7).monospacedDigit()
                }.frame(maxWidth: .infinity).contentShape(Rectangle())
              }.foregroundStyle(item == .timer && audio.remaining != nil ? peach : .white)
            }
          }
          .padding(.vertical, compact ? 12 : 17)
          .background(.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 26))
          .overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.11)))
          .padding(.top, compact ? 6 : 13)
        }
        .padding(.horizontal, 22).padding(.bottom, compact ? 12 : 18)
      }.frame(maxWidth: 500).frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .simultaneousGesture(
          DragGesture(minimumDistance: 35).onEnded { drag in
            if drag.startLocation.y < g.size.height * 0.64
              && abs(drag.translation.width) > abs(drag.translation.height)
            {
              audio.step(drag.translation.width < 0 ? 1 : -1)
            }
          }
        )
        .background {
          GeometryReader { bg in
            Image("Lake").resizable().frame(width: bg.size.width, height: bg.size.height)
              .hueRotation(
                .degrees(
                  [0, -22, 24, 192, 97, 210, 270, 152, 245, 335][
                    audio.selected ?? Player.tracks.count])
              )
              .animation(.easeInOut(duration: 0.6), value: audio.selected)
            LinearGradient(
              stops: [
                .init(color: .clear, location: 0.39),
                .init(color: night.opacity(0.8), location: 0.55),
                .init(color: night, location: 0.75),
              ], startPoint: .top, endPoint: .bottom)
          }.ignoresSafeArea()
        }
    }
    .foregroundStyle(.white).buttonStyle(.plain)
    .accessibilityHidden(sleeping)
    .overlay {
      if sleeping {
        Button {
          sleeping = false
        } label: {
          Color.black.ignoresSafeArea().contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("Wake screen")
      }
    }
    .statusBarHidden(sleeping)
    .persistentSystemOverlays(sleeping ? .hidden : .automatic)
    .sheet(item: $panel) { item in
      Controls(panel: item).presentationDetents(
        item == .mixer || item == .lab ? [.large] : [.medium, .large]
      ).presentationDragIndicator(
        .visible)
    }
    .sheet(isPresented: $naming) {
      SaveMix().presentationDetents([.height(230)]).presentationDragIndicator(.visible)
    }
    .alert(
      "Drift",
      isPresented: Binding(get: { audio.error != nil }, set: { if !$0 { audio.error = nil } })
    ) {
      Button("OK") { audio.error = nil }
    } message: {
      Text(audio.error ?? "")
    }
  }
  func label(_ item: Panel) -> String {
    if item == .timer, let s = audio.remaining { return String(format: "%d:%02d", s / 60, s % 60) }
    return item == .timer ? "Timer" : item.rawValue
  }
  func skip(_ delta: Int) -> some View {
    Button {
      audio.step(delta)
    } label: {
      Image(systemName: delta == 1 ? "forward.end.fill" : "backward.end.fill")
        .font(.system(size: 23)).frame(width: 48, height: 48)
    }.accessibilityLabel(delta == 1 ? "Next sound" : "Previous sound")
  }
}

private struct SaveMix: View {
  @EnvironmentObject private var audio: Player
  @Environment(\.dismiss) private var dismiss
  @State private var name = ""
  @FocusState private var focused: Bool
  private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
  private var taken: Bool {
    (audio.saved + Player.presets).contains {
      $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame
    }
  }
  private var valid: Bool { !trimmed.isEmpty && trimmed.count <= 30 && !taken }
  private func save() {
    guard valid else { return }
    audio.bookmark(trimmed)
    dismiss()
  }
  var body: some View {
    NavigationStack {
      VStack(alignment: .leading, spacing: 12) {
        TextField("Mix name", text: $name)
          .focused($focused).autocorrectionDisabled()
          .submitLabel(.done).onSubmit(save)
          .padding().background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 14))
        Text(taken ? "That name is already in use." : "Choose a name up to 30 characters.")
          .font(.footnote).foregroundStyle(taken || trimmed.count > 30 ? peach : Color.secondary)
        Spacer()
      }
      .padding()
      .navigationTitle("Save mix").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save", action: save).disabled(!valid)
        }
      }
      .onAppear { focused = true }
    }.tint(peach)
  }
}
