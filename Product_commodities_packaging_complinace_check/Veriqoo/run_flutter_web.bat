@echo off
cd /d "%~dp0"
echo ==========================================================
echo Starting Veriqoo Flutter Web with LabelLens in Chrome...
echo ==========================================================
if exist ".env" (
  "C:\Users\vishal\flutter\bin\flutter.bat" run -d chrome --dart-define-from-file=.env
) else (
  "C:\Users\vishal\flutter\bin\flutter.bat" run -d chrome
)
pause
