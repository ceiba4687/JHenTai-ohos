# JHenTai-ohos development

JHenTai-ohos uses the CPF-Flutter SDK for HarmonyOS builds. The regular Flutter SDK
remains available for Android, iOS, and desktop development. The HarmonyOS
wrapper only changes environment variables for its own process and does not
replace the system Flutter installation.

## Pinned toolchain

- Flutter OH: `3.44.9+ohos-0.0.1-canary1`
- Framework revision: `39285df71a97ffe0c23241dcc459d997a9d8b7c6`
- Dart: `3.12.2`
- DevEco command-line tools: `26.0.0.821`
- HarmonyOS SDK: `26.0.0.105` Release
- Target: HarmonyOS 7 / API 26 (`targetSdkVersion: 26.0.0`)
- Minimum compatible SDK: `5.1.0(18)`
- Default Flutter OH location:
  `C:\devlope\flutter-ohos\3.44.9+ohos-0.0.1-canary1`

The 3.44 Canary tag is required because current JHenTai dependencies require
Dart 3.12. The latest stable Flutter OH 3.41 release only includes Dart 3.11.
The SDK is pinned to a tag and must not be upgraded with `flutter upgrade`.

The same Flutter OH revision also builds with DevEco command-line tools
`26.0.1.450` and HarmonyOS SDK `26.0.1.130`. The target remains API 26.

## Commands

Run all HarmonyOS Flutter commands through the project wrapper:

```powershell
.\tool\flutter-ohos.ps1 doctor -v
.\tool\flutter-ohos.ps1 pub get
.\tool\flutter-ohos.ps1 analyze --no-pub
.\tool\flutter-ohos.ps1 test --no-pub
.\tool\build-ohos.ps1 -Mode debug -NoCodesign
```

The app entry point is `lib/src/main.dart`; do not use Flutter's default
`lib/main.dart` target.

For slow GitHub dependencies, set the proxy only for the current terminal:

```powershell
$env:JHENTAI_GIT_PROXY = 'http://127.0.0.1:4787'
.\tool\flutter-ohos.ps1 pub get
```

The wrapper accepts these optional path overrides:

- `JHENTAI_FLUTTER_OHOS_HOME`
- `JHENTAI_DEVECO_TOOL_HOME`
- `JHENTAI_JAVA_HOME`

## Update source and release versions

Update checks and the update dialog use the Releases in
`ceiba4687/JHenTai-ohos`. Only published, non-prerelease versions with a `.hap`
asset are eligible. Tags support `v8.0.16` and `v8.0.16-ohos.1` formats; a
version without the OHOS suffix is treated as port revision 1.

For a second port release of the same upstream version, increment the OHOS
revision as well as the build number. The updater ignores build metadata.
For upstream `v8.0.18+348` (`826856df`), the release tag is
`v8.0.18-ohos.2`, the pubspec version is `8.0.18-ohos.2+348`, and
`ohos/AppScope/app.json5` uses `8.0.18-ohos.2` with version code `348`.

Flutter OH converts the version name to `8.0.18.2` in the HAP. The About
page and update check convert this installed version back to `8.0.18-ohos.2`.
Keep the suffix on release tags so older OHOS builds can discover the update.

## Signing

Unsigned HAP builds are sufficient for compile checks. To run on a device,
open the `ohos` directory in DevEco Studio, then configure an automatic or
release signature under `File > Project Structure > Signing Configs`.

Build output is written to `build/ohos/hap`. The default device architecture
is `ohos-arm64`; use `ohos-x64` for a Windows x64 emulator.

## Plugin policy

HarmonyOS plugin ports are sourced from the official CPF-Flutter repositories
and pinned in `pubspec.yaml`. A package that is not listed in the generated
`.flutter-plugins-dependencies` `ohos` section has no native HarmonyOS
implementation and must not be assumed to work at runtime.

The `just_audio_ohos` pin includes [CPF-Flutter's SDK 26.0.1 compatibility
fix](https://gitcode.com/CPF-Flutter/fluttertpc_just_audio/pull/113) for
`MediaSource`. The main `just_audio` package at that revision also declares
`JustAudioOhosPlugin`. When updating either pin, check that
`ohos/entry/src/main/ets/plugins/GeneratedPluginRegistrant.ets` registers
that plugin exactly once.

The current build registers these 19 OHOS plugins:

```text
audio_session
battery_plus
device_info_plus
file_picker_ohos
fluttertoast
http_proxy
just_audio_ohos
local_auth_ohos
package_info_plus
path_provider_ohos
permission_handler_ohos
receive_sharing_intent
saver_gallery
share_plus
sqflite_ohos
sqlite3_flutter_libs
url_launcher_ohos
wakelock_plus_ohos
webview_flutter_ohos
```

The app declares Internet and biometric permissions. Its entry ability accepts
HarmonyOS share intents so gallery URLs and image-page URLs can be opened from
other apps. Saving images uses the HarmonyOS asset-creation dialog supplied by
`saver_gallery`; it does not request Android storage permissions.

## Platform limitations

- `screen_brightness` has no OHOS implementation. Custom reader brightness is
  hidden on HarmonyOS; keep-screen-awake remains available through
  `wakelock_plus_ohos`.
- `pasteboard` has no OHOS image implementation. Image-copy actions are hidden;
  system sharing and saving to the gallery remain available.
- The DevEco API 26 emulator cannot complete the external URL callback,
  rotation, or first-time IME flow reliably because its system UI/graphics
  process exits. Verify these workflows on physical hardware.
- The system document picker opens correctly, but automated emulator input
  cannot return exactly one extra gallery directory. Verify the single-folder
  result on a physical device.
- Biometric authentication and headset/audio-route behavior require matching
  physical hardware.
- The checked HAP is unsigned. Device deployment requires a DevEco signing
  configuration.
- Compile and unit-test verification do not replace device testing of database,
  WebView, authentication, sharing, and media workflows.

## Verified output

The unsigned debug or release build is produced at:

```text
build\ohos\hap\entry-default-unsigned.hap
```

Inspect the packaged `module.json` for bundle `top.jtmonster.jhentai.ohos`,
the version from `ohos/AppScope/app.json5`, the installed compile SDK version,
target API 26, and minimum API 18.

The HarmonyOS bundle name intentionally has the `.ohos` suffix. The Android
application keeps `top.jtmonster.jhentai`, allowing the native HarmonyOS build
and the Android build in ZhuoyiTong to be installed at the same time.

## Upstream 8.0.16 sync

Merged upstream through `486c29422d220e7d4541b7b057ecda7895353e80`
(`8.0.16+333`). The pinned Flutter OH SDK, plugin revisions, and independent
HarmonyOS bundle name are retained.

The new tag editor scrolls in short windows, including landscape bottom sheets
and tablet dialogs. Resetting a custom tag color now restores the inherited
color when the edit is confirmed.

Validation on 2026-09-05:

- All 10 Flutter tests pass, including OHOS tag editing, color reset, landscape
  layouts, network-setting updates, volume events, and bundle identity.
- Static analysis reports 0 errors and 73 existing warnings, compared with
  0 errors and 74 warnings before the merge. No new warnings were introduced;
  `flutter analyze` still exits nonzero because of the existing diagnostics.
- The unsigned `ohos-arm64` release HAP builds successfully. Its packaged
  metadata reports `8.0.16` (`333`), release mode, target API 26, and minimum
  API 18. All 19 OHOS plugins remain registered, and the HAP includes the arm64
  Flutter engine, application, and SQLite libraries.

The 8.0.16 x64 debug build was also tested on the existing Pura X View emulator
(HarmonyOS 7.0.0.105 / API 26) on 2026-09-05:

- Upgrading from 8.0.14 preserved application data. Startup, database and plugin
  initialization, and dashboard loading succeeded without an unhandled Flutter
  exception. Four handled connection timeouts appeared in the captured log.
- Domain fronting switched off and back on immediately. Page cache duration
  changed from 1h to 3d and persisted when reopening the page; image cache
  duration changed from 7d to 14d. Both durations were restored afterward.
- The unsupported refresh-rate control remained hidden on OHOS.
- The production tag editor was exercised through a temporary local fixture:
  its bottom sheet, dialog, custom color picker, color reset, and status-change
  confirmation worked. The fixture made no account or network changes; the
  emulator was not logged in, so server-side tag updates were not tested.
- Sending the emulator's rotation command crashed the Windows emulator process
  with DevEco error `00802003` (Emulator 26.0.0.400). Landscape device testing
  remains blocked by that emulator failure; the Flutter landscape widget tests
  pass. The emulator was restarted and the normal application restored.

The earlier checks below were performed on 8.0.14. Physical-device smoke
testing of 8.0.16 is still pending.

## Emulator verification

The debug app has been built, signed through DevEco Studio, installed, and
launched on an `ohos-x64` emulator running HarmonyOS 7.0.0 / API 26. Startup,
database initialization, update checks, plugin registration, and the tag
translation database completed without a Flutter platform exception. The same
build was also launched successfully on an OpenHarmony 6.1.1 / API 24 emulator,
confirming compatibility above the configured minimum API 18.

The `ohos-arm64` debug build has also been installed and launched on a Huawei
SGT-AL10 physical device running HarmonyOS 7.0.0 / API 26. The device reported
the independent `top.jtmonster.jhentai.ohos` bundle, an arm64 native library
path, successful service and database initialization, and no unhandled Flutter
exception during startup.

The Dart `sqlite3` package does not recognize OHOS as a built-in platform.
JHenTai therefore overrides its library resolver on OHOS and loads
`libsqlite3.so`, which is packaged by `sqlite3_flutter_libs`.

Domain fronting has been verified on the API 26 emulator: after enabling
`Bypass SNI blocking`, gallery browsing succeeds. The emulator cannot use the
Windows host proxy through `127.0.0.1`; configure it with a host-reachable
address when an endpoint requires the local proxy.

Volume-key page turning uses the HarmonyOS InputKit `inputConsumer` API. The
listener is active only while the reader requests it, and consumes volume-up
and volume-down events so the system volume does not change while turning
pages.
