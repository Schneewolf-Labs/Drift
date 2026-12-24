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
let symbols = ["waveform", "cloud.fill", "mountain.2.fill", "cloud.rain.fill"]
enum Panel: String, Identifiable, CaseIterable {
  case mixer = "Mixer"
  case timer = "Sleep timer"
  case saved = "Saved"
  case about = "About Drift"
  var id: String { rawValue }
  var icon: String {
    switch self {
    case .mixer: "slider.horizontal.3"
    case .timer: "moon.zzz"
    case .saved: "heart"
    case .about: "info.circle"
    }
  }
}

struct Home: View {
  @EnvironmentObject var audio: Player
  @State private var panel: Panel?
  @State private var naming = false
  @State private var name = ""
  var body: some View {
    GeometryReader { g in
      let compact = g.size.height < 680
      VStack(spacing: 0) {
        HStack(spacing: 8) {
          Image(systemName: "waveform").foregroundStyle(peach)
          Text("Drift").font(.system(size: 25, weight: .semibold, design: .rounded))
          Spacer()
          Button {
            panel = .about
          } label: {
            Image(systemName: "info.circle").frame(width: 44, height: 44)
          }.accessibilityLabel("About Drift")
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
                name = ""
                naming = true
              }
            } label: {
              Image(systemName: audio.favorite ? "heart.fill" : "heart")
                .foregroundStyle(audio.favorite ? peach : .white).font(.title3)
                .frame(width: 44, height: 44)
            }.accessibilityLabel(audio.favorite ? "Remove from saved" : "Save sound")
          }
          HStack(spacing: 7) {
            ForEach(0..<(audio.selected == nil ? 5 : 4), id: \.self) { i in
              let active = (audio.selected ?? 4) == i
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
            ForEach([Panel.mixer, .timer, .saved]) { item in
              Button {
                panel = item
              } label: {
                VStack(spacing: 7) {
                  Image(systemName: item.icon).font(.system(size: 21)).frame(height: 24)
                  Text(label(item)).font(.subheadline.weight(.medium)).monospacedDigit()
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
              .hueRotation(.degrees([0, -22, 24, 192, 335][audio.selected ?? 4]))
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
    .sheet(item: $panel) { item in
      Controls(panel: item).presentationDetents([.medium, .large]).presentationDragIndicator(
        .visible)
    }
    .alert("Save mix", isPresented: $naming) {
      TextField("Mix name", text: $name)
      Button("Save") { audio.bookmark(String(name.prefix(30))) }.disabled(
        name.trimmingCharacters(in: .whitespaces).isEmpty)
      Button("Cancel", role: .cancel) {}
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
