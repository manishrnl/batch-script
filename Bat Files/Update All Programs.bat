@echo off
:: Keep CMD window open even if path contains spaces and '&'
if /i "%~1" neq "--persistent" (
    cmd /k "call "%~f0" --persistent"
    exit /b
)

setlocal enabledelayedexpansion
title Winget Auto-Updater [Spring Boot Log Style]

:: Generate real ESC character (0x1B) for ANSI colors in CMD
for /F "delims=#" %%E in ('"prompt #$E# & for %%F in (1) do rem"') do set "ESC=%%E"

set "RESET=%ESC%[0m"
set "BOLD=%ESC%[1m"
set "DIM=%ESC%[2m"
set "GREEN=%ESC%[32m"
set "YELLOW=%ESC%[33m"
set "RED=%ESC%[31m"
set "CYAN=%ESC%[36m"
set "MAGENTA=%ESC%[35m"

set "APP_NAME=WingetAutoUpdater"
set "LOGGER=c.m.w.WingetUpdaterRunner"
set "PID_NUM=%random%"
set "LOGFILE=%~dp0winget-update.log"

1> "%LOGFILE%" echo %YELLOW%"================================================================================"%YELLOW%
1>> "%LOGFILE%" echo %MAGENTA%Starting%MAGENTA% %MAGENTA%%APP_NAME%%MAGENTA% %MAGENTA%[PID %PID_NUM%]

call :LOG "INFO" "Starting %APP_NAME% v1.4.0 using Java/CMD runtime on %COMPUTERNAME% (%USERNAME%)"
call :LOG "INFO" "Log file target: %LOGFILE%"

call :LOG "INFO" "[1/5] Checking winget CLI availability in PATH..."
where winget >nul 2>&1
if errorlevel 1 (
    call :LOG "ERROR" "winget executable not found in PATH. Install App Installer from Microsoft Store."
    goto :SHUTDOWN
)
call :LOG "INFO" "winget CLI verified and ready."

call :LOG "INFO" "[2/5] Refreshing winget package sources..."
for /f "usebackq delims=" %%L in (`winget source update --disable-interactivity 2^>^&1`) do (
    call :LOG_WINGET_LINE "%%L"
)
set "src_exit=!errorlevel!"
if !src_exit! equ 0 (
    call :LOG "INFO" "Package sources updated successfully (exitCode=!src_exit!)"
) else (
    call :LOG "WARN" "Package source refresh returned exitCode=!src_exit! (continuing with cached sources)"
)

call :LOG "INFO" "[3/5] Scanning all installed applications for available upgrades (--include-unknown)..."
for /f "usebackq delims=" %%L in (`winget upgrade --include-unknown --accept-source-agreements 2^>^&1`) do (
    call :LOG_WINGET_LINE "%%L"
)
set "scan_exit=!errorlevel!"
if !scan_exit! equ 0 (
    call :LOG "INFO" "Installed app scan completed successfully (exitCode=!scan_exit!)"
) else (
    call :LOG "WARN" "Installed app scan finished with exitCode=!scan_exit!"
)

echo.
echo %YELLOW%================================================================================%RESET%
echo %CYAN%Enter Package IDs to SKIP, separated by commas (e.g., Microsoft.AppInstaller, Google.Chrome)%RESET%
echo %YELLOW%Tip: Skip Microsoft.AppInstaller or Microsoft.WindowsTerminal to avoid closing this console.%RESET%
echo %CYAN%Press ENTER to upgrade all detected packages:%RESET%
set "skip_list="
set /p "skip_list=> "

set "pinned_any=0"
if defined skip_list (
    call :LOG "INFO" "[4/5] Applying temporary winget pins for skipped packages..."
    for %%A in ("%skip_list:,=" "%") do (
        set "pkg=%%~A"
        for /f "tokens=* delims= " %%P in ("!pkg!") do set "pkg=%%P"
        if defined pkg (
            call :LOG "INFO" "Pinning package id=[!pkg!] to skip during this run..."
            winget pin add --id "!pkg!" --force >nul 2>&1
            if not errorlevel 1 (
                set "pinned_any=1"
                call :LOG "INFO" "Pinned package id=[!pkg!]"
            ) else (
                call :LOG "WARN" "Unable to pin package id=[!pkg!]; verify exact ID from scan output"
            )
        )
    )
) else (
    call :LOG "INFO" "[4/5] No packages marked to skip."
)

echo.
echo %CYAN%Press Ctrl + C to abort, or press any key to execute upgrades...%RESET%
pause >nul

call :LOG "INFO" "[5/5] Executing upgrades for detected packages via --source winget..."
for /f "usebackq delims=" %%L in (`winget upgrade --all --include-unknown --source winget --accept-source-agreements --accept-package-agreements 2^>^&1`) do (
    call :LOG_WINGET_LINE "%%L"
)
set "upg_exit=!errorlevel!"
if !upg_exit! equ 0 (
    call :LOG "INFO" "All upgrades completed cleanly (exitCode=0)"
) else (
    call :LOG "WARN" "Upgrade command exited with exitCode=!upg_exit! (check installer/network/admin rights)"
)

if "%pinned_any%"=="1" (
    call :LOG "INFO" "Cleaning up temporary pins applied during this session..."
    for %%A in ("%skip_list:,=" "%") do (
        set "pkg=%%~A"
        for /f "tokens=* delims= " %%P in ("!pkg!") do set "pkg=%%P"
        if defined pkg (
            call :LOG "INFO" "Removing temporary pin for id=[!pkg!]..."
            winget pin remove --id "!pkg!" >nul 2>&1
            call :LOG "INFO" "Unpinned package id=[!pkg!]"
        )
    )
)

:SHUTDOWN
call :LOG "INFO" "Shutting down %APP_NAME%. Full log written to: %LOGFILE%"
echo.
echo %CYAN%Console held open by cmd /k. Type exit or close the window when finished.%RESET%
exit /b 0

:LOG_WINGET_LINE
set "RAW_LINE=%~1"
:: Trim leading/trailing spaces
for /f "tokens=* delims= " %%T in ("!RAW_LINE!") do set "CLEAN_LINE=%%T"
if not defined CLEAN_LINE exit /b 0

:: Skip pure table separator lines like ------
if "!CLEAN_LINE:~0,6!"=="------" exit /b 0

set "W_LVL=INFO"
echo "!CLEAN_LINE!" | findstr /i /c:"Failed" /c:"error" /c:"Unable" >nul 2>&1 && set "W_LVL=WARN"

call :LOG "!W_LVL!" "[winget] !CLEAN_LINE!"
exit /b 0

:LOG
:: %~1 = LEVEL (INFO | WARN | ERROR), %~2 = message
set "LVL=%~1"
set "MSG=%~2"
set "TS=%date% %time%"
set "LVL_COLOR=%GREEN%"
set "LVL_PAD= INFO"

if /i "!LVL!"=="WARN" (
    set "LVL_COLOR=%YELLOW%"
    set "LVL_PAD= WARN"
)
if /i "!LVL!"=="ERROR" (
    set "LVL_COLOR=%RED%%BOLD%"
    set "LVL_PAD=ERROR"
)

:: Colored Spring Boot style line to console
echo %DIM%!TS!%RESET% !LVL_COLOR!%BOLD%!LVL_PAD!%RESET% %MAGENTA%%PID_NUM%%RESET% %DIM%-%RESET% %CYAN%[  main] : %RESET%%YELLOW%!MSG!%YELLOW%

:: Clean plain-text Spring Boot style line to log file
1>> "%LOGFILE%" echo !TS! !LVL_PAD! %PID_NUM% - [ main] : %RESET%%YELLOW%!MSG!%YELLOW%
exit /b 0