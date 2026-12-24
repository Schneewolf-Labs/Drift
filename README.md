# Drift

An offline iPhone noise mixer for Schneewolf Labs. Open Drift.xcodeproj in Xcode, select Drift and an iPhone running iOS 17 or later, then Run. The project uses Apple frameworks only. The checked-in WAVs and artwork are ready to build.

## Mixing with other apps

Open Settings from the gear icon and turn on **Mix with other audio** before pressing Play. Balance Drift against music or podcasts with the in-app volume slider. The preference persists across launches and defaults to off. When mixing is on, Drift leaves Now Playing to the other app.

## Testing

Use Product → Test on a disposable simulator. The UI test changes local favorites, mixer levels and volume. Before release, test on a physical phone with headphones and the speaker. Check uninterrupted loops, the last 30 seconds of the timer with the screen locked, lock-screen controls, an incoming call, and unplugging headphones.

On a phone, try starting Drift before and after a podcast with mixing enabled. Verify both stay audible with the screen locked, the Lock Screen controls the podcast, and the Drift timer fades only Drift.

## Assets

The Sound plugin supplied the stereo source recording. Raw audio and continuation files stay local. Tools/Prepare.py trims and crossfades the rain bed, and uses Accelerate to equalize and disperse the recording for three band-limited noise loops. To rebuild the WAVs, place the original 68-second stereo recording in Originals/ as the only WAV and run `python3 Tools/Prepare.py` from the project root on macOS. ImageGen supplied the lake art. Tools/Icon.swift renders the icon on macOS.

## Distribution

Drift — White Noise is registered under `com.schneewolflabs.drift` for Schneewolf Labs LLC. Increment CURRENT_PROJECT_VERSION in Drift.xcconfig before uploading the next build. Review Store.md, publish support and privacy pages, supply screenshots, complete store disclosures, select free pricing and verify a signed archive through TestFlight before submission.
