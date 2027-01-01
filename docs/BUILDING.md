# Building SKYBOND INFINITE

## Android cloud build
1. Open the repository's **Actions** tab.
2. Select **SKYBOND Android Build**.
3. Press **Run workflow** on the main branch.
4. Open the completed run and download the artifact named `SKYBOND-INFINITE-Android-debug`.

The workflow uses Godot 4.4.1, OpenJDK 17, Android SDK platform 34 and an ARM64 debug export preset. A successful workflow is required before calling the APK build verified.

## Controls
- Touch buttons: pitch up/down, roll left/right, boost and brake.
- Keyboard: W/S pitch, A/D roll, Shift boost.
- Camera button switches chase and cockpit views.
- Pause and graphics buttons are available in the HUD.

## Current playable systems
- Procedural river valley, mountains, clouds and riverside houses.
- Basic aircraft flight controller with acceleration, lift approximation, banking and boost.
- Eight sequential checkpoint gates and score tracking.
- Smooth, Medium, High and Ultra quality toggles.

## Not yet complete
This is an evolving game build, not a finished commercial flight simulator. Flight handling needs device playtesting and tuning. Audio, save data, aircraft selection, rival AI, mission progression, detailed terrain art, accessibility options and final performance profiling remain future work.
