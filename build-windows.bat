@echo off
echo Media Downloader - Windows build
flutter pub get
flutter config --enable-windows-desktop
flutter build windows --release
echo.
echo Done. Open: build\windows\x64\runner\Release\media_downloader.exe
pause
