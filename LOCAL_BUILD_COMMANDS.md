# f.Tintia — local build commands (Windows)

Flutter lives at `C:\src\flutter\flutter\bin\flutter.bat` (Flutter 3.50.4 stable).
Project folder: `C:\Users\Jeremic\f.Tintia`

## One-time setup

If `flutter` is not recognized in a terminal, either reopen the terminal
after adding `C:\src\flutter\flutter\bin` to your PATH (Environment
Variables settings), or use the full path `C:\src\flutter\flutter\bin\flutter.bat`,
or paste this once per session:

```powershell
$env:Path += ";C:\src\flutter\flutter\bin"
```

Enable the Windows desktop runner (once):

```powershell
flutter config --enable-windows-desktop
```

## Everyday commands (run from the project folder)

```powershell
cd C:\Users\Jeremic\f.Tintia

flutter pub get       # after pubspec.yaml changes; commit pubspec.lock afterwards
flutter gen-l10n      # after editing any .arb file in lib/l10n
flutter analyze       # must print "No issues found!"
flutter format lib    # format Dart sources (or: dart format lib/widgets/image_viewer.dart)
```

## Run the app locally (Windows, hot reload)

```powershell
flutter run -d windows
```

While it runs: `r` = hot reload, `R` = hot restart, `q` = quit.

## Release builds

```powershell
flutter build windows --release
# output: build\windows\x64\runner\Release\f_tintra.exe

flutter build apk --release
# output: build\app\outputs\flutter-apk\app-release.apk
# NOTE: APK needs the Android SDK (install Android Studio once).
```

Windows builds need Visual Studio 2022+ with the
"Desktop development with C++" workload. `flutter doctor` shows what's
missing on your machine.

## Troubleshooting

```powershell
flutter doctor        # overall health check (PATH, VS, Android SDK, devices)
flutter clean         # delete build outputs; follow with flutter pub get
```

- "'flutter' is not recognized" → terminal was opened before PATH was
  edited. Close and reopen it, or use the `$env:Path` line above.
- After editing translations in `lib/l10n/*.arb`, always run
  `flutter gen-l10n` before `flutter analyze`.
- CI builds on GitHub Actions when a commit message contains `[build]`;
  a local `flutter analyze` with no issues means CI will pass that step.
