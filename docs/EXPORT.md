# Exporting BAYLINE

## 1. Install export templates

Godot editor → **Editor → Manage Export Templates → Download and Install** (must match your Godot version, 4.3+).

## 2. Windows / Linux / macOS

1. **Project → Export → Add… → Windows Desktop** (or Linux/macOS).
2. Defaults are fine. Optional: set icon (uses `icon.svg`), enable `embed_pck` for a single-file build.
3. **Export Project** → ship the `.exe` / `.x86_64` / `.app` (or zip it).

Tips:
- Windows: sign the exe or expect SmartScreen warnings; a cheap OV code-signing cert removes them.
- macOS: export from a Mac, then `codesign --deep --force --sign - Bayline.app` for local testing.

## 3. Android (APK / AAB)

One-time setup:
1. Install [Android Studio](https://developer.android.com/studio) (for SDK + platform tools) and a JDK 17.
2. Godot → **Editor → Editor Settings → Export → Android**: set Android SDK path and the debug keystore (Godot can generate one automatically).
3. **Project → Install Android Build Template** (keeps gradle files in `android/build`).

Per-release:
1. **Project → Export → Add… → Android**.
2. Recommended preset tweaks for this project:
   - Package name: `com.yourstudio.bayline`
   - Min SDK 24, Target/Compile SDK 34+
   - Architecture: `arm64-v8a` (release), add `armeabi-v7a` only if you need very old devices
   - Texture format: ETC2 ASTC (project setting already enabled)
   - Orientation: landscape (already set in project settings)
3. **Export Project** → `.apk` for sideloading/testing, `.aab` for Google Play upload.
4. Test on a mid-range device; the mobile renderer + dynamic resolution should hold 60 fps on anything with a 2019+ Adreno/Mali GPU.

## 4. Versioning & CI (optional)

- Bump `config/version` in `project.godot` each release.
- CI idea (GitHub Actions): `godot --headless --import` then run `gdparse` over `scripts/`, then export via `godot --headless --export-release "Windows Desktop" build/Bayline.exe`.

## 5. First-run asset import

Opening the project in the editor once generates `.import` files for the WAVs/SVG. Those
`.import` metadata files are machine-local; commit them or not per your team's preference
(single-dev: commit them for reproducible builds).
