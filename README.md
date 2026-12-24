# Drift

An offline iPhone noise mixer for Schneewolf Labs. Open Drift.xcodeproj in Xcode, select Drift and an iPhone running iOS 17 or later, then Run. The project uses Apple frameworks only. The checked-in rain loop and artwork are ready to build.

## Sound design

Drift synthesizes white, pink, brown, green, blue, violet, grey and Deep Space in stereo at 48 kHz. Pink, brown, blue and violet use approximate spectral slopes. Green emphasizes midrange, grey emphasizes bass and treble, and Deep Space is a filtered low rumble. Rain is a 43-second stereo recording.

Noise Lab blends adjacent colors while retaining rain. Its four adjustments apply to the entire mix and save with favorites. The player volume remains independent. The moon hides the interface behind a black screen. Tap anywhere to wake it. The system can still lock the phone.

## Mixing with other apps

Open Settings from the gear icon and turn on **Mix with other audio** before pressing Play. Balance Drift against music or podcasts with the in-app volume slider. The preference persists across launches and defaults to off. When mixing is on, Drift leaves Now Playing to the other app.

## Testing

For signal checks and saved-mix migration, run `swiftc -O Drift/Noise.swift Tools/SignalTests/main.swift -o /tmp/drift-signals && /tmp/drift-signals` on macOS.

Use Product → Test on a disposable simulator. The UI test changes local favorites, mixer levels and volume. Before release, test on a physical phone with headphones and the speaker. Check uninterrupted loops, the last 30 seconds of the timer with the screen locked, lock-screen controls, an incoming call, and unplugging headphones.

On a phone, try starting Drift before and after a podcast with mixing enabled. Verify both stay audible with the screen locked, the Lock Screen controls the podcast, and the Drift timer fades only Drift.

## Assets

The Sound plugin supplied the stereo source recording. Raw audio and continuation files stay local. Tools/Prepare.py trims and crossfades the rain bed. To rebuild Rain.wav, place the original 68-second stereo recording in Originals/ as the only WAV and run `python3 Tools/Prepare.py` from the project root on macOS. ImageGen supplied the lake art. Tools/Icon.swift renders the icon on macOS.

## Distribution

Drift — White Noise is registered under `com.schneewolflabs.drift` for Schneewolf Labs LLC. Increment CURRENT_PROJECT_VERSION in Drift.xcconfig before uploading the next build. Review Store.md, publish support and privacy pages, supply screenshots, complete store disclosures, select free pricing and verify a signed archive through TestFlight before submission.
