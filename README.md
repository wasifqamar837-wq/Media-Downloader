# Media Downloader

Professional Flutter app (Android + Windows) for downloading **your own or
explicitly authorized direct media files** (MP4, MP3, JPG, PNG, etc.).

## Legal scope
- Direct file URLs only, with an authorization confirmation before download.
- YouTube / social platform page URLs are **not** extracted. The app explains
  the official route (YouTube Studio for your own videos, Premium offline)
  and offers to open the link in the browser.
- No DRM, authentication, or access-control bypass. No third-party
  downloader APIs.

## Features
- Dashboard: paste / analyze / download, image preview, file info
- Download manager: progress %, speed, ETA, pause/resume (HTTP Range),
  cancel, retry, queue, persisted history
- Media library: Videos / Images / Audio / Other folders, open/play, delete
- Settings: theme (light/dark/system), English/Urdu, download folder
  (Windows), quality preference, storage used, clear history
- Responsive UI: sidebar (NavigationRail) on wide/Windows screens,
  bottom navigation on Android/narrow screens

## Architecture
- `lib/main.dart` — UI (shell, home, downloads, library, settings)
- `lib/app_state.dart` — state, settings/history persistence, download engine
- `lib/services.dart` — URL validation, platform detection, link analysis
- `lib/models.dart` — download task model, formatting helpers
- `lib/l10n.dart` — English/Urdu strings

## Build
Android APK:
```
flutter pub get
flutter build apk --release
```
Windows EXE (must be built on Windows):
```
flutter pub get
flutter config --enable-windows-desktop
flutter build windows --release
```
Or double-click `build-windows.bat`. Output:
`build\windows\x64\runner\Release\media_downloader.exe` (keep the whole folder).

GitHub Actions workflow `.github/workflows/build.yml` builds both the APK
and the Windows EXE on GitHub runners.

Urdu beginner instructions: see `README-URDU.txt`.
