@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

echo ============================================
echo   Article Generator v5 - Release (Auto)
echo ============================================
echo.

rem ====== GitHub repo config ======
set GITHUB_OWNER=zaomeng
set GITHUB_REPO=article-generator

rem ====== Read current version ======
powershell -ExecutionPolicy Bypass -File "%~dp0scripts\get_version.ps1" > "%TEMP%\ver.tmp"
if errorlevel 1 (
  echo [ERROR] Cannot read version.json
  pause
  exit /b 1
)
set /p OLD_VER=<"%TEMP%\ver.tmp"
del "%TEMP%\ver.tmp" 2>nul

rem ====== Bump patch version ======
powershell -ExecutionPolicy Bypass -File "%~dp0scripts\bump_version.ps1" > "%TEMP%\ver.tmp"
if errorlevel 1 (
  echo [ERROR] Cannot bump version
  pause
  exit /b 1
)
set /p NEW_VER=<"%TEMP%\ver.tmp"
del "%TEMP%\ver.tmp" 2>nul

echo Old: !OLD_VER!
echo New: !NEW_VER!
echo.

set CHANGELOG=Bug fixes and improvements
echo !NEW_VER!> "%~dp0version.txt"

echo [1/4] Cleaning old zip...
if exist "dist\ArticleGenerator_v*.zip" del /q "dist\ArticleGenerator_v*.zip"

echo [2/4] Building...
call "%~dp0build.bat"
if errorlevel 1 (
  echo [ERROR] Build failed
  pause
  exit /b 1
)

set "RELEASE_DIR=dist\ArticleGenerator"
set "RELEASE_ZIP=dist\ArticleGenerator_v!NEW_VER!.zip"

if not exist "%RELEASE_DIR%" (
  echo [ERROR] Release dir not found: %RELEASE_DIR%
  pause
  exit /b 1
)

echo [3/4] Creating ZIP...
powershell -ExecutionPolicy Bypass -Command "Compress-Archive -Path '%RELEASE_DIR%\*' -DestinationPath '%RELEASE_ZIP%' -Force"
if not exist "%RELEASE_ZIP%" (
  echo [ERROR] ZIP failed
  pause
  exit /b 1
)
echo [OK] ZIP: %RELEASE_ZIP%

echo.
echo [4/4] GitHub Release...

gh --version >nul 2>&1
if errorlevel 1 (
  echo [SKIP] gh CLI not installed
  goto done
)

gh auth status >nul 2>&1
if errorlevel 1 (
  echo [SKIP] gh not logged in
  goto done
)

if "%GITHUB_OWNER%"=="" (
  echo [SKIP] GITHUB_OWNER not configured
  goto done
)

set TAG=v!NEW_VER!

gh release view !TAG! --repo !GITHUB_OWNER!/!GITHUB_REPO! >nul 2>&1
if errorlevel 1 (
  echo Creating release !TAG! ...
  gh release create !TAG! "%RELEASE_ZIP%" --repo !GITHUB_OWNER!/!GITHUB_REPO! --title "!TAG!" --notes "!CHANGELOG!"
) else (
  echo Updating release !TAG! ...
  gh release upload !TAG! "%RELEASE_ZIP%" --repo !GITHUB_OWNER!/!GITHUB_REPO! --clobber
)

:done
echo.
echo ============================================
echo   DONE: !OLD_VER! -^> !NEW_VER!
echo ============================================
echo.
if not "%GITHUB_OWNER%"=="" (
  echo GitHub: https://github.com/!GITHUB_OWNER!/!GITHUB_REPO!/releases
)
echo ZIP: %RELEASE_ZIP%
echo.
pause
endlocal
