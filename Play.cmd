@echo off
setlocal
cd /d "%~dp0"
if not exist "tools\user" mkdir "tools\user"
if not exist "tools\temp" mkdir "tools\temp"
set "APPDATA=%~dp0tools\user"
set "TEMP=%~dp0tools\temp"
set "TMP=%TEMP%"
set "LOCALAPPDATA=%~dp0tools\user\local"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
set "XDG_CACHE_HOME=%TEMP%"
set "__GL_SHADER_DISK_CACHE=0"
if /i "%~1"=="v11" goto release11
if /i "%~1"=="v10" goto release10
if /i "%~1"=="v9" goto release9
if /i "%~1"=="v8" goto release8
if /i "%~1"=="v7" goto release7
if not "%~1"=="" goto previous
:release11
if exist "build\DungeonCrawlerCarl-v11.exe" (
    start "" "build\DungeonCrawlerCarl-v11.exe"
    exit /b 0
)
:release10
if exist "build\DungeonCrawlerCarl-v10.exe" (
    start "" "build\DungeonCrawlerCarl-v10.exe"
    exit /b 0
)
:release9
if exist "build\DungeonCrawlerCarl-v9.exe" (
    start "" "build\DungeonCrawlerCarl-v9.exe"
    exit /b 0
)
:release8
if exist "build\DungeonCrawlerCarl-v8.exe" (
    start "" "build\DungeonCrawlerCarl-v8.exe"
    exit /b 0
)
:release7
if exist "build\DungeonCrawlerCarl-v7.exe" (
    start "" "build\DungeonCrawlerCarl-v7.exe"
    exit /b 0
)
goto release6
:previous
if /i "%~1"=="v6" goto release6
if not "%~1"=="" goto release5
:release6
if exist "build\DungeonCrawlerCarl-v6.exe" (
    start "" "build\DungeonCrawlerCarl-v6.exe"
    exit /b 0
)
:release5
if /i not "%~1"=="v1" if /i not "%~1"=="v2" if /i not "%~1"=="v3" if /i not "%~1"=="v4" if exist "build\DungeonCrawlerCarl-v5.exe" (
    start "" "build\DungeonCrawlerCarl-v5.exe"
    exit /b 0
)
if /i not "%~1"=="v1" if /i not "%~1"=="v2" if /i not "%~1"=="v3" if exist "build\DungeonCrawlerCarl-v4.exe" (
    start "" "build\DungeonCrawlerCarl-v4.exe"
    exit /b 0
)
if /i not "%~1"=="v1" if /i not "%~1"=="v2" if exist "build\DungeonCrawlerCarl-v3.exe" (
    start "" "build\DungeonCrawlerCarl-v3.exe"
    exit /b 0
)
if /i not "%~1"=="v1" if exist "build\DungeonCrawlerCarl-v2.exe" (
    start "" "build\DungeonCrawlerCarl-v2.exe"
    exit /b 0
)
if exist "build\DungeonCrawlerCarl.exe" (
    start "" "build\DungeonCrawlerCarl.exe"
    exit /b 0
)
where.exe godot >nul 2>nul
if errorlevel 1 (
    echo The Windows build is missing. Install Godot 4.7.2 on PATH to run from source.
    pause
    exit /b 1
)
if not exist ".godot\imported\" (
    call godot --headless --path . --import
    if errorlevel 1 exit /b 1
)
call godot --path .
