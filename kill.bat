@echo off
setlocal enabledelayedexpansion
title CKSRT - Unblock & Relaunch

:: --- Config (must match the blocker) ---
set "CACHE_FILE=%~dp0blocked_cache.txt"
set "IFEO=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"

:: --- Admin check ---
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [ERROR] Run as Administrator.
    pause
    exit /b 1
)

if not exist "%CACHE_FILE%" (
    echo [ERROR] No cache file found:
    echo         "%CACHE_FILE%"
    echo Nothing to undo.
    pause
    exit /b 1
)

echo ==========================================
echo  Step 1/3 - Removing IFEO Blocks
echo ==========================================
set "REMOVED=0"
set "SKIPPED=0"

for /f "usebackq delims=" %%F in ("%CACHE_FILE%") do (
    set "FNAME=%%~nxF"
    set "CURRENT="

    :: Read the current Debugger value (if any)
    for /f "tokens=2,*" %%A in ('reg query "%IFEO%\!FNAME!" /v Debugger 2^>nul ^| findstr /i "REG_SZ"') do set "CURRENT=%%B"

    :: Only touch it if it points at OUR dead debugger
    set "ISOURS=0"
    if defined CURRENT (
        echo(!CURRENT!| findstr /i /c:"NonExistentDebugger.exe" >nul && set "ISOURS=1"
    )

    if "!ISOURS!"=="1" (
        reg delete "%IFEO%\!FNAME!" /v Debugger /f >nul 2>&1
        if !errorLevel! equ 0 (
            echo   [UNBLOCKED] !FNAME!
            set /a REMOVED+=1
        ) else (
            echo   [FAILED]    !FNAME! - registry delete failed
        )
    ) else (
        echo   [SKIPPED]   !FNAME! - already clean / not ours
        set /a SKIPPED+=1
    )
)

echo.
echo [INFO] Removed: !REMOVED!   Skipped: !SKIPPED!

echo.
echo ==========================================
echo  Step 2/3 - Relaunching Blocked Programs
echo ==========================================
echo  This will start EVERY .exe listed in the cache,
echo  elevated (because this script is elevated).
echo.
echo  Press any key to continue, or close this window to abort.
pause >nul
echo.

set "LAUNCHED=0"
for /f "usebackq delims=" %%F in ("%CACHE_FILE%") do (
    if exist "%%F" (
        echo   [STARTING] %%~nxF
        start "" /d "%%~dpF" "%%F"
        set /a LAUNCHED+=1
    ) else (
        echo   [MISSING]  %%F
    )
)

echo.
echo [INFO] Relaunched: !LAUNCHED! program^(s^).

echo.
echo ==========================================
echo  Step 3/3 - Deleting Cache File
echo ==========================================
del /f /q "%CACHE_FILE%" >nul 2>&1
if exist "%CACHE_FILE%" (
    echo [WARN] Could not delete cache. Remove it manually:
    echo        "%CACHE_FILE%"
) else (
    echo [OK] Cache file deleted.
)

echo.
echo ==========================================
echo  DONE! !REMOVED! blocks removed, !LAUNCHED! relaunched.
echo ==========================================
pause
endlocal
exit /b 0
