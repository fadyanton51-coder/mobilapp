@echo off
setlocal
set "FLUTTER=flutter"
where flutter >nul 2>nul
if errorlevel 1 (
  if exist "D:\download\flutter_windows_3.38.9-stable\flutter\bin\flutter.bat" (
    set "FLUTTER=D:\download\flutter_windows_3.38.9-stable\flutter\bin\flutter.bat"
  ) else (
    echo Flutter was not found. Add Flutter\bin to PATH or edit this script.
    pause
    exit /b 1
  )
)
call %FLUTTER% create --platforms=android --org com.example .
if errorlevel 1 exit /b 1
call %FLUTTER% pub get
if errorlevel 1 exit /b 1
echo Setup complete. Configure Firebase, then run: flutter run
pause
