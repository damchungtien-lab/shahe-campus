@echo off
setlocal
cd /d "%~dp0"
set "version="
for /f "tokens=2 delims==" %%a in ('findstr /b "config/version=" game\project.godot') do set "version=%%~a"
if defined version if exist "build\WindLetters-%version%\Shahe.exe" if exist "build\WindLetters-%version%\Shahe.pck" (
    start "" /D "%~dp0build\WindLetters-%version%" "%~dp0build\WindLetters-%version%\Shahe.exe"
    exit /b
)
if exist "build\WindLetters\Shahe.exe" if exist "build\WindLetters\Shahe.pck" (
    start "" /D "%~dp0build\WindLetters" "%~dp0build\WindLetters\Shahe.exe"
    exit /b
)
if exist ".tools\Godot_v4.8-stable_win64.exe" if exist "game\.godot\uid_cache.bin" (
    start "" "%~dp0.tools\Godot_v4.8-stable_win64.exe" --path "%~dp0game"
    exit /b
)
echo Please extract the Windows package into build\WindLetters or see README.md.
pause
