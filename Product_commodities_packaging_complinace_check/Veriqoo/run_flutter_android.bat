@echo off
cd /d "%~dp0"
echo ==========================================================
echo Starting Veriqoo on Connected Android Device (CPH2401)...
echo ==========================================================
if exist ".env" (
  "C:\Users\vishal\flutter\bin\flutter.bat" run -d CPH2401 --dart-define-from-file=.env
) else (
  "C:\Users\vishal\flutter\bin\flutter.bat" run -d CPH2401
)
pause
