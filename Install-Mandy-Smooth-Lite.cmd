@echo off
rem Mandy Smooth-Lite installer. Opens a window; the scripts next to it (installer-window.ps1 and
rem installer.ps1) are plain text: open them in Notepad to see everything they do.
rem   Install-Mandy-Smooth-Lite.cmd              opens the window
rem   Install-Mandy-Smooth-Lite.cmd -Terminal    installs in the terminal, asking questions
rem   Install-Mandy-Smooth-Lite.cmd -Calibrate   recalculates the shortcut in the terminal
if "%~1"=="" (
  start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0installer-window.ps1"
  exit /b
)
if /i "%~1"=="-Terminal" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer.ps1"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer.ps1" %*
)
echo.
pause
