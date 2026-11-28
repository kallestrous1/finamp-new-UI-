# Build and Test Finamp Locally

This guide explains how to run a development build on a Windows PC or install a debug build on an Android phone. It is for testing local code changes, not publishing a release.

## Before you start

- Open PowerShell in the project root: `C:\Users\Kalle\finamp project\finamp-new-UI-`
- This repository pins Flutter **3.47.9** in `.flutter-version` and `.fvmrc`. Use that version if possible. Check with `flutter --version`.
- Install Flutter and run `flutter doctor -v`. Fix the items for the platform you intend to run.
- Fetch dependencies once after checkout or after dependency changes:

```powershell
flutter pub get
```

Finamp needs a reachable Jellyfin server and a music library to test most screens. The app should still launch without one, but library screens may show setup or empty states.

## Run a Windows debug build for UI iteration

### Required setup

Install Visual Studio 2022 with the **Desktop development with C++** workload, including the Windows SDK and CMake tools. `flutter doctor -v` should show Windows desktop development as ready. Visual Studio Code alone is not enough; the C++ build tools are required.

Install Rustup with the stable **MSVC** toolchain as well. The Windows plugins `flutter_discord_rpc` and `smtc_windows` build Rust code through Cargokit; the CI workflow installs Rust for this reason. Make sure `%USERPROFILE%\.cargo\bin` is on PATH so `rustup`, `cargo`, and `rustc` are visible to Flutter/MSBuild. Open a new PowerShell window after changing PATH. NuGet is used for some native dependencies; Flutter may download/use it during the first native build.

The fastest feedback loop is to launch the app in debug mode from the project checkout and keep the Flutter command running. That gives you a real Windows app window and lets Flutter update Dart UI code without rebuilding and reinstalling the app after every edit.

### One-time setup

1. Open PowerShell and change to the project root:

   ```powershell
   Set-Location 'C:\Users\Kalle\finamp project\finamp-new-UI-'
   ```

   Select the repository-pinned Flutter executable for this PowerShell session. On this PC:

   ```powershell
   $flutter = 'C:\Users\Kalle\Downloads\flutter-3.47.9\bin\flutter.bat'
   & $flutter --version
   ```

   In PowerShell, assigning `$flutter` does not change which SDK the bare `flutter` command invokes. Use `& $flutter ...` for every Flutter command below when the global SDK is a different version.

2. Confirm Flutter is visible and check the Windows toolchain:

   ```powershell
   & $flutter --version
   & $flutter doctor -v
   ```

   This repository pins Flutter **3.47.9**. Use that version for repeatable builds. A newer SDK can break dependencies even when `flutter pub get` succeeds. On this PC, the pinned SDK is available at `C:\Users\Kalle\Downloads\flutter-3.47.9\bin\flutter.bat`; if your global `flutter --version` differs, either install/select 3.47.9 with FVM or invoke the pinned executable directly.

3. Make sure Windows desktop appears as a device:

   ```powershell
   & $flutter devices
   ```

   If Windows is missing, enable the target with `& $flutter config --enable-windows-desktop`, restart PowerShell, and check `& $flutter doctor -v` again. Resolve any Visual Studio/CMake/Windows SDK errors reported there.

4. Resolve dependencies after a fresh checkout, Flutter version change, or dependency change:

   ```powershell
   & $flutter pub get
   ```

   For normal UI edits, you do not need to run this again unless dependencies changed.

### Launch and iterate

```powershell
# Select the pinned SDK for this session; do not use bare `flutter` below.
$flutter = 'C:\Users\Kalle\Downloads\flutter-3.47.9\bin\flutter.bat'

# Cargokit needs rustup visible to the native Windows build.
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"

# Verify the selected SDK, then launch the app.
& $flutter --version
& $flutter run -d windows
```

If `flutter --version` reports anything other than 3.47.9, continue using `& $flutter ...` so the project's pinned SDK is actually selected.

The message `Nuget.exe not found, trying to download or use cached version.` is informational during the first Windows build. The attempt may still succeed. If the build stops, identify the later compile error; for example, `nativeapi`'s `Isolate.create` error means the wrong Flutter/Dart SDK was used, not that NuGet caused the failure.

The first launch compiles the Windows runner and its native plugins, so it can take noticeably longer than later edits. Flutter opens the debug app in a desktop window. Keep this PowerShell terminal open; it is attached to the running app and displays build errors, logs, and hot-reload results.

After editing and saving Dart UI code, focus the run terminal and press:

- `r` — hot reload the Dart changes while keeping the current app state. This is the usual action for layout, color, text, and widget changes.
- `R` — hot restart the Dart app and reset its in-memory state. Use this if a change affects initialization or the screen is not reflecting a stateful change.
- `h` — show the other Flutter run-terminal shortcuts.
- `q` — stop the debug app and end the Flutter run session.

Hot reload does not rerun `main()` or a widget's `initState()`. If the change affects startup setup, stored configuration, native Windows code, assets that are loaded only at startup, or a plugin, stop the app with `q` and launch `flutter run -d windows` again. Flutter's hot-reload behavior is documented at [docs.flutter.dev/tools/hot-reload](https://docs.flutter.dev/tools/hot-reload).

Finamp needs a reachable Jellyfin server and selected music library to show real library content. Sign in once in the debug app; its app data is separate from an installed release/store version. If there is no server configured, the app can still open, but music views may show setup or empty states.

### Optional: build a standalone Windows debug bundle

Use this when you need an executable bundle without the attached hot-reload session. This is slower for repeated UI iteration because changes require rebuilding and relaunching.

```powershell
flutter build windows --debug
```

The generated build is under `build\windows\`. Locate the executable with:

```powershell
Get-ChildItem build\windows -Filter finamp.exe -Recurse
```

To rebuild after a change, run `flutter build windows --debug` again. For interactive UI work, use the attached `flutter run -d windows` loop above instead.

### Windows run troubleshooting

- **`flutter` is not recognized:** add the Flutter SDK's `bin` directory to PATH, open a new PowerShell window, and verify with `Get-Command flutter` and `flutter --version`.
- **Windows device is absent:** run `flutter config --enable-windows-desktop`, restart the terminal, then check `flutter devices` and `flutter doctor -v`.
- **Visual Studio or CMake errors:** install/modify Visual Studio 2022 to include **Desktop development with C++**, the Windows SDK, and CMake tools; rerun `flutter doctor -v`.
- **`Building with plugins requires symlink support`:** enable Windows Developer Mode, which permits Flutter to create plugin symlinks. Run `start ms-settings:developers`; on Windows 11 25H2 open **System > Advanced > For developers** and turn on **Developer Mode**, then accept the prompt. This requires administrator access. Reopen PowerShell and retry `& $flutter run -d windows`. If the setting is disabled on a managed PC, an administrator may need to enable it.
- **`Nuget.exe not found, trying to download or use cached version`:** this is usually a first-build informational message; Flutter may download/use its cached NuGet copy. Continue to the final build result. If the build fails, troubleshoot the later actual compiler error rather than treating this message as the cause.
- **`LNK1168: cannot open ... Finamp.exe for writing`:** an existing Finamp process is holding the debug executable open. Close the Finamp debug window and stop its `flutter run` session by pressing `q`, then retry the build. Do not start a second Flutter build while the same debug app is still running.
- **Build fails after switching Flutter versions:** run `flutter --version`, compare with `.flutter-version`/`.fvmrc`, then run `flutter pub get` using the selected SDK.
- **App opens but shows no music:** configure a reachable Jellyfin server and select a music library in the debug app.

## Run on an Android phone

### Required setup

Install Android Studio (the IDE itself is optional after setup, but the Android SDK and platform tools are required). In Android Studio's SDK Manager, install the Android SDK, platform tools, and command-line tools. Use Java 17 as recommended by the project contributor guide. Accept the Android licenses:

```powershell
flutter doctor --android-licenses
```

On the phone, enable **Developer options** and **USB debugging**, connect it with a data-capable USB cable, unlock it, and accept the computer authorization prompt.

### Run directly on the phone

```powershell
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with the ID shown by `flutter devices`, for example:

```powershell
flutter run -d R58M123456A
```

This builds, installs, and launches a debug build. Keep the terminal open for logs and hot reload. You can also choose an Android emulator shown by `flutter devices`.

### Build an APK to install or share locally

```powershell
flutter build apk --debug
```

The APK is created at:

```text
build\app\outputs\flutter-apk\app-debug.apk
```

Install it on a connected device with:

```powershell
flutter install -d <device-id>
```

Or copy the APK to the phone and open it there, allowing installation from that file source if Android asks. This is a debug build for personal testing, not a store release.

Finamp gives Android debug builds the `.debug` application ID suffix, so a debug install can usually live alongside the store/release app as a separate app. It has separate app data and may ask you to sign in and select a library again.

## iPhone and iOS note

An iPhone build cannot be compiled or installed from this Windows PC. iOS builds require macOS and Xcode. To test on iPhone, use a Mac with Xcode and the required Apple signing setup, then run `flutter devices` and `flutter run -d <iPhone-device-id>` from the project. iOS simulator builds also require macOS/Xcode.

## Common problems

- **`flutter` command not found:** Install Flutter and add its `bin` folder to `PATH`, then open a new terminal. Confirm with `flutter --version`.
- **Wrong Flutter version:** Match `.flutter-version` (`3.47.9`). If using FVM, run the equivalent commands as `fvm flutter ...` after installing that version.
- **No device listed:** Run `flutter devices`; check USB debugging, cable, authorization prompt, Android SDK/platform tools, and `flutter doctor -v`.
- **Windows desktop target missing:** Enable it with `flutter config --enable-windows-desktop`, install the Visual Studio C++ workload, then reopen the terminal and check `flutter doctor -v`.
- **Android build errors about licenses or SDK components:** Run `flutter doctor --android-licenses`, install the requested SDK components, and rerun `flutter doctor -v`.
- **Windows reports unclosed Flutter/Dart caches:** The project contributor guide notes that the Pub cache and project should be on the same drive. Check the Pub cache location before cleaning or moving anything.
- **Build hangs at `assembleDebug`:** First allow Gradle time to finish its initial dependency/build work. If it repeatedly fails, capture the full terminal error and consult the Android debug build troubleshooting section in `CONTRIBUTING.md` before cleaning build outputs.
- **App launches but shows no music:** Log into a reachable Jellyfin server and select a music library. This is expected if the server is unavailable or no library is selected.

## Useful commands

```powershell
flutter --version
flutter doctor -v
flutter devices
flutter pub get
flutter run -d windows
flutter run -d <device-id>
flutter build windows --debug
flutter build apk --debug
```

For additional platform and repository-specific notes, see `CONTRIBUTING.md`. Avoid release builds for local UI testing; Android release builds need signing configuration, and they can conflict with an installed store version.
