@echo off
chcp 65001 >nul
echo ========================================
echo Article Generator v5 - Build
echo ========================================
echo.

cd /d "%~dp0"

echo [1/5] Checking PyInstaller...
python -c "import PyInstaller" 2>nul
if errorlevel 1 (
    echo PyInstaller not found, installing...
    pip install pyinstaller
)

echo.
echo [2/5] Cleaning old files...
if exist "build" rmdir /s /q "build"
if exist "dist" rmdir /s /q "dist"

echo.
echo [3/5] Building BusinessManager...
pyinstaller --name="BusinessManager" ^
    --windowed ^
    --onedir ^
    --noupx ^
    --clean ^
    --noconfirm ^
    --hidden-import=tkinter ^
    --hidden-import=tkinter.ttk ^
    --hidden-import=tkinter.scrolledtext ^
    --hidden-import=configparser ^
    --hidden-import=requests ^
    业务管理器.py

echo.
echo [4/5] Building aigoogle...
pyinstaller --name="aigoogle" ^
    --console ^
    --onedir ^
    --noupx ^
    --clean ^
    --noconfirm ^
    --collect-all=playwright ^
    --hidden-import=asyncio ^
    --hidden-import=bs4 ^
    --hidden-import=lxml ^
    --hidden-import=docx ^
    aigoogle.py

echo.
echo [5/5] Organizing release files...

rem Create output directory
set "OUTPUT_DIR=dist\ArticleGenerator"
if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"

echo Copying main program...
xcopy "dist\BusinessManager\*.*" "%OUTPUT_DIR%\" /E /I /Y >nul

echo Copying generator and dependencies...
if not exist "dist\aigoogle\_internal" (
    echo Warning: aigoogle build may be incomplete
    copy "dist\aigoogle\aigoogle.exe" "%OUTPUT_DIR%\" >nul
) else (
    xcopy "dist\aigoogle\*.*" "%OUTPUT_DIR%\" /E /I /Y >nul
)

echo Copying config files...
copy "config.ini" "%OUTPUT_DIR%\" >nul
copy "version.txt" "%OUTPUT_DIR%\" >nul
copy "version.json" "%OUTPUT_DIR%\" >nul

echo Creating startup script...
(
echo @echo off
echo chcp 65001 ^>nul
echo cd /d "%%~dp0"
echo start "" "BusinessManager.exe"
) > "%OUTPUT_DIR%\Start.bat"

echo.
echo ========================================
echo Build completed!
echo ========================================
echo.
echo Output: %OUTPUT_DIR%
echo.
dir /b "%OUTPUT_DIR%\*.exe" 2>nul
echo.
