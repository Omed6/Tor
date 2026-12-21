# TapPulse Pro — Flutter Auto Clicker

A high-detail Flutter Auto Clicker app packaged with a custom iOS app icon (`Assets.xcassets/AppIcon.appiconset`) and a ready-to-use **GitHub Actions** workflow to build an unsigned `.ipa` file.

## Features
- **Single, Multi-Target & Swipe Modes**
- **Precision Timing:** Configurable click interval (20ms–2000ms) and anti-detect random jitter (±0–250ms)
- **Stop Conditions:** Run indefinitely, stop after max clicks, or stop after max duration
- **Interactive Target Pad:** Drag target markers (`T1`, `T2`, ...) and add new points live
- **Live Logs & Stats:** Session clicks, CPS, total clicks, and timestamped tap logs
- **Settings:** Haptic feedback toggle, system click sound cue, counter/log reset

## How to Build the `.ipa` Using GitHub
1. Extract this ZIP and push all files (including `.github/workflows/build_ios.yml`) to a new GitHub repository.
2. Go to the **Actions** tab in your GitHub repository.
3. Select **Build iOS IPA** and run it (it also runs automatically on every push to `main`).
4. Once finished, download **TapPulsePro-IPA** from the workflow **Artifacts** section.
5. Install the `.ipa` on your iPhone using AltStore, Sideloadly, TrollStore, or your own signing certificate.
