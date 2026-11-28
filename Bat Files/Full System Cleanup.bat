@echo off
if /i "%~1" neq "--persistent" (
    set "SELF=%~f0"
    setlocal EnableDelayedExpansion
    set "SELF_ESC=!SELF:&=^&!"
    cmd /k call "!SELF_ESC!" --persistent
    exit /b
)

setlocal EnableDelayedExpansion
title Windows 11 Deep System & Temp Cleanup Suite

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

set "APP_NAME=Win11DeepCleanup"
set "LOGGER=c.m.w.DeepCleanupRunner"
set "PID_NUM=%random%"
set "LOGFILE=%~dp0Win11_Deep_Cleanup.log"

:: Store tracking state in %ProgramData% so Step 1 (%TEMP% cleanup) NEVER deletes it
set "STATE_DIR=%ProgramData%\Win11DeepCleanup_%PID_NUM%"
mkdir "%STATE_DIR%" >nul 2>&1

set "F_BEFORE=%STATE_DIR%\before.txt"
set "F_STEP_FMT=%STATE_DIR%\step_fmt.txt"
set "F_TOT_BYTES=%STATE_DIR%\tot_bytes.txt"
set "F_TOT_FMT=%STATE_DIR%\tot_fmt.txt"
set "F_EQ=%STATE_DIR%\equation.txt"

1> "%LOGFILE%" echo ================================================================================
1>> "%LOGFILE%" echo Starting %APP_NAME% [PID %PID_NUM%]

call :LOG "INFO" "Starting %APP_NAME% on %COMPUTERNAME% (%USERNAME%)"
call :LOG "INFO" "Log file target: %LOGFILE%"

net session >nul 2>&1
if %errorlevel% neq 0 (
    call :LOG "ERROR" "Administrator privileges are required for deep system cleanup."
    echo %YELLOW%Please right-click this .bat file and select "Run as administrator".%RESET%
    if exist "%STATE_DIR%" rmdir /s /q "%STATE_DIR%" >nul 2>&1
    pause
    exit /b 1
)
call :LOG "INFO" "Administrator privileges verified."

powershell -NoProfile -Command "[System.IO.File]::WriteAllText('%F_TOT_BYTES%', '0'); [System.IO.File]::WriteAllText('%F_EQ%', '')" >nul 2>&1
set "STEP_FREED_FMT=0.00 MB"
set "TOTAL_FREED_FMT=0.00 MB"
set "BREAKDOWN_EQ=0.00 MB"
set "RUN_ALL=0"

cls
echo %CYAN%%BOLD%================================================================================%RESET%
echo %CYAN%%BOLD%      WINDOWS 11 IN-DEPTH TEMP ^& SYSTEM SPACE CLEANUP (TRACKED IN MB / GB)%RESET%
echo %CYAN%%BOLD%================================================================================%RESET%
echo %GREEN%  [A] One-time YES for ALL steps%RESET% - runs all 9 steps automatically without repeated Y prompts
echo %CYAN%  [M] Manual Y/N at EACH step%RESET% - shows Details ^& Command and asks Y/N per step
echo %CYAN%%BOLD%================================================================================%RESET%
set "MODE="
set /p MODE="%YELLOW%  Enter A for one-time Y for all, or M for each step (A/M): %RESET%"
if /i "!MODE!"=="A" (
    set "RUN_ALL=1"
    call :LOG "INFO" "Approval mode selected: [A] One-time YES for all 9 steps."
) else (
    set "RUN_ALL=0"
    call :LOG "INFO" "Approval mode selected: [M] Manual Y/N per step."
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 1: User TEMP & Windows TEMP Folders
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 1/9 - 10 pct] User Temp and Windows System Temp Files"
echo   %MAGENTA%Details : Deletes temporary files in user TEMP and C:\Windows\Temp. Locked files are skipped safely."%MAGENTA%
echo   %MAGENTA%Command : Get-ChildItem '$env:TEMP','C:\Windows\Temp' -Force ^| Remove-Item -Recurse -Force"%MAGENTA%
call :SHOULD_RUN "1"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "1"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 1 sub-task: Cleaning user temp folder [%TEMP%]"%YELLOW%
    powershell -NoProfile -Command "Get-ChildItem -Path $env:TEMP -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 1 sub-task: Cleaning Windows system temp folder [C:\Windows\Temp]"%YELLOW%
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\Temp' -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 1"
) else (
    call :RECORD_SKIP "Step 1"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 2: Windows Prefetch Cache
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 2/9 - 20 pct] Windows Prefetch Cache"
echo   %MAGENTA%DETAILS : Removes old app launch prefetch (.pf) files from C:\Windows\Prefetch. Windows rebuilds them automatically.%MAGENTA%
echo   %MAGENTA%Command : Get-ChildItem 'C:\Windows\Prefetch' -Force ^| Remove-Item -Recurse -Force%MAGENTA%
call :SHOULD_RUN "2"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "2"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 2 sub-task: Scanning and removing prefetch files in [C:\Windows\Prefetch]"%YELLOW%
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\Prefetch' -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 2"
) else (
    call :RECORD_SKIP "Step 2"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 3: Windows Update Downloaded Installer Cache
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 3/9 - 32 pct] Windows Update Downloaded Installer Cache"
echo   %MAGENTA%DETAILS : Stops wuauserv, clears downloaded payloads in C:\Windows\SoftwareDistribution\Download, and restarts wuauserv.%MAGENTA%
echo   %MAGENTA%Command : Stop-Service wuauserv -Force -NoWait; Remove SoftwareDistribution\Download\*; Start-Service wuauserv%MAGENTA%
call :SHOULD_RUN "3"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "3"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 3 sub-task: Stopping Windows Update service [wuauserv]"%YELLOW%
    powershell -NoProfile -Command "Get-Service -Name wuauserv -ErrorAction SilentlyContinue | Stop-Service -Force -NoWait -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2"
    call :LOG "INFO" "Step 3 sub-task: Clearing downloaded update files in [C:\Windows\SoftwareDistribution\Download]"
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\SoftwareDistribution\Download' -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    call :LOG "INFO" "Step 3 sub-task: Starting Windows Update service [wuauserv]"
    powershell -NoProfile -Command "Get-Service -Name wuauserv -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 3"
) else (
    call :RECORD_SKIP "Step 3"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 4: Delivery Optimization & Old System/CBS Logs
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 4/9 - 44 pct] Delivery Optimization Cache and Old Log Files"
echo   %MAGENTA%DETAILS : Clears Delivery Optimization cache and removes *.log/*.etl older than 7 days in C:\Windows\Logs and C:\Windows\Panther.%MAGENTA%
echo   %MAGENTA%Command : Stop-Service DoSvc -Force -NoWait; Clean DeliveryOptimization + Logs older than 7d; Start-Service DoSvc%MAGENTA%
call :SHOULD_RUN "4"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "4"
    call :LOG "INFO" "Step 4 sub-task: Stopping Delivery Optimization service [DoSvc]"
    powershell -NoProfile -Command "Get-Service -Name DoSvc -ErrorAction SilentlyContinue | Stop-Service -Force -NoWait -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2"
    call :LOG "INFO" "Step 4 sub-task: Clearing [C:\Windows\SoftwareDistribution\DeliveryOptimization]"
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\SoftwareDistribution\DeliveryOptimization' -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    call :LOG "INFO" "Step 4 sub-task: Removing *.log and *.etl older than 7 days in [C:\Windows\Logs]"
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\Logs' -Include *.log,*.etl -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force -ErrorAction SilentlyContinue"
    call :LOG "INFO" "Step 4 sub-task: Removing installer logs in [C:\Windows\Panther]"
    powershell -NoProfile -Command "Get-ChildItem -Path 'C:\Windows\Panther' -Include *.log,*.etl -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue"
    call :LOG "INFO" "Step 4 sub-task: Starting Delivery Optimization service [DoSvc]"
    powershell -NoProfile -Command "Get-Service -Name DoSvc -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 4"
) else (
    call :RECORD_SKIP "Step 4"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 5: Recycle Bin Across All Drives
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 5/9 - 56 pct] Recycle Bin (All Drives)"
echo   %MAGENTA%DETAILS : Permanently empties deleted files in the Recycle Bin across all connected drives.%RED%
echo   %MAGENTA%Command : Clear-RecycleBin -Force%RED%
call :SHOULD_RUN "5"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "5"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 5 sub-task: Emptying Recycle Bin across all drives"%YELLOW%
    powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 5"
) else (
    call :RECORD_SKIP "Step 5"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 6: Explorer Thumbnail & Icon Cache
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 6/9 - 68 pct] Explorer Thumbnail and Icon Cache"
echo   %MAGENTA%DETAILS : Removes cached thumbnail and icon database files (*.db) under LocalAppData\Microsoft\Windows\Explorer.%MAGENTA%
echo   %MAGENTA%Command : Get-ChildItem '$env:LOCALAPPDATA\Microsoft\Windows\Explorer' -Filter '*.db' ^| Remove-Item -Force%MAGENTA%
call :SHOULD_RUN "6"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "6"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 6 sub-task: Removing *.db thumbnail and icon cache files in [%LOCALAPPDATA%\Microsoft\Windows\Explorer]"%YELLOW%
    powershell -NoProfile -Command "$exp = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Explorer'; Get-ChildItem -Path $exp -Filter '*.db' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue"
    call :MEASURE_END "Step 6"
) else (
    call :RECORD_SKIP "Step 6"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 7: Browser & GPU/Shader Caches
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 7/9 - 78 pct] Browser Cache and GPU/Shader Caches"
echo   %MAGENTA%DETAILS : Clears Cache, Code Cache, GPUCache, Dawn caches, and ShaderCache for Edge, Chrome, and Brave (passwords/bookmarks untouched).%MAGENTA%
echo   %MAGENTA%Command : Remove-Item on Edge/Chrome/Brave Cache, Code Cache, GPUCache, ShaderCache%MAGENTA%
call :SHOULD_RUN "7"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "7"
    for %%B in (
        "Microsoft Edge|%LOCALAPPDATA%\Microsoft\Edge\User Data"
        "Google Chrome|%LOCALAPPDATA%\Google\Chrome\User Data"
        "Brave Browser|%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data"
    ) do (
        for /f "tokens=1,2 delims=|" %%N in ("%%~B") do (
            set "B_NAME=%%N"
            set "B_ROOT=%%O"
            call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 7 sub-task: Cleaning cache folders for [!B_NAME!] at [!B_ROOT!]"%YELLOW%
            powershell -NoProfile -Command "$r = [Environment]::GetEnvironmentVariable('B_ROOT'); $cacheFolders = @('Cache','Code Cache','GPUCache','DawnGraphiteCache','DawnWebGPUCache','ShaderCache','GrShaderCache'); if ($r -and (Test-Path $r)) { Get-ChildItem -Path $r -Directory -ErrorAction SilentlyContinue | ForEach-Object { $p = $_.FullName; foreach ($cf in $cacheFolders) { $target = Join-Path $p $cf; if (Test-Path $target) { Remove-Item -Path (Join-Path $target '*') -Recurse -Force -ErrorAction SilentlyContinue } } } }"
        )
    )
    call :MEASURE_END "Step 7"
) else (
    call :RECORD_SKIP "Step 7"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 8: Developer & Package Manager Caches
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 8/9 - 88 pct] Developer and Package Manager Caches"
echo   %MAGENTA%DETAILS : Clears rebuildable caches for pip, npm, NuGet, and Gradle if present. Source code repositories are untouched.%MAGENTA%
echo   %MAGENTA%Command : Remove-Item on pip\Cache, npm-cache, .nuget\packages, .gradle\caches%MAGENTA%
call :SHOULD_RUN "8"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "8"
    for %%D in (
        "pip cache|%LOCALAPPDATA%\pip\Cache"
        "npm cache|%APPDATA%\npm-cache"
        "NuGet packages|%USERPROFILE%\.nuget\packages"
        "Gradle caches|%USERPROFILE%\.gradle\caches"
    ) do (
        for /f "tokens=1,2 delims=|" %%K in ("%%~D") do (
            set "D_NAME=%%K"
            set "D_PATH=%%L"
            call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 8 sub-task: Cleaning [!D_NAME!] at [!D_PATH!]"%YELLOW%
            powershell -NoProfile -Command "$p = [Environment]::GetEnvironmentVariable('D_PATH'); if ($p -and (Test-Path $p)) { Get-ChildItem -Path $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }"
        )
    )
    call :MEASURE_END "Step 8"
) else (
    call :RECORD_SKIP "Step 8"
)
echo.

:: ----------------------------------------------------------------------------
:: STEP 9: Windows Component Store (WinSxS) Deep Cleanup via DISM
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[Step 9/9 - 96 pct] Windows Component Store (WinSxS) Cleanup"
echo   %MAGENTA%DETAILS : Runs DISM to remove superseded Windows update components safely. May take 2-5 minutes.%MAGENTA%
echo   %MAGENTA%Command : dism /Online /Cleanup-Image /StartComponentCleanup%MAGENTA%
call :SHOULD_RUN "9"
if "!DO_STEP!"=="1" (
    call :MEASURE_START "9"
    call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Step 9 sub-task: Running DISM component store cleanup (/StartComponentCleanup)"%YELLOW%
    dism /Online /Cleanup-Image /StartComponentCleanup
    call :MEASURE_END "Step 9"
) else (
    call :RECORD_SKIP "Step 9"
)
echo.

powershell -NoProfile -Command "$raw = if (Test-Path '%F_TOT_BYTES%') { [System.IO.File]::ReadAllText('%F_TOT_BYTES%').Trim() } else { '0' }; [decimal]$tot = 0; [void][decimal]::TryParse($raw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$tot); $out = if ($tot -le 0) { '0.00 MB' } elseif ($tot -lt 1GB) { '{0:N2} MB' -f ($tot / 1MB) } else { '{0:N2} GB' -f ($tot / 1GB) }; [System.IO.File]::WriteAllText('%F_TOT_FMT%', $out)" >nul 2>&1
if exist "%F_TOT_FMT%" set /p TOTAL_FREED_FMT=<"%F_TOT_FMT%"
if exist "%F_EQ%" set /p BREAKDOWN_EQ=<"%F_EQ%"
if not defined BREAKDOWN_EQ set "BREAKDOWN_EQ=0.00 MB"

if exist "%STATE_DIR%" rmdir /s /q "%STATE_DIR%" >nul 2>&1

call :LOG %GREEN%"INFO"%GREEN% %GREEN%"[TASK IS 100 PERCENT COMPLETED] Cleanup finished!"%GREEN%
call :LOG %GREEN%"INFO"%GREEN% %GREEN%"Space freed breakdown: !BREAKDOWN_EQ! = !TOTAL_FREED_FMT!"%GREEN%
call :LOG %GREEN%"INFO"%GREEN% %GREEN%"Total space freed during this run: !TOTAL_FREED_FMT!"%GREEN%
call :LOG %YELLOW%"INFO"%YELLOW% %YELLOW%"Full log saved to: %LOGFILE%"%YELLOW%
pause
exit /b 0

:SHOULD_RUN
set "DO_STEP=0"
if "!RUN_ALL!"=="1" (
    set "DO_STEP=1"
    exit /b 0
)
set "ANS="
set /p ANS="%YELLOW%  Proceed with Step %~1? (Y/N): %RESET%"
if /i "!ANS!"=="Y" set "DO_STEP=1"
exit /b 0

:MEASURE_START
set "STEP_FREED_FMT=0.00 MB"
call :LOG "INFO" "Measuring baseline free space before Step %~1..."
powershell -NoProfile -Command "$free = [decimal](Get-PSDrive -Name C).Free; [System.IO.File]::WriteAllText('%F_BEFORE%', $free.ToString([System.Globalization.CultureInfo]::InvariantCulture))" >nul 2>&1
exit /b 0

:MEASURE_END
set "STEP_LABEL=%~1"
call :LOG "INFO" "Calculating space freed by !STEP_LABEL!..."
powershell -NoProfile -Command "$bRaw = if (Test-Path '%F_BEFORE%') { [System.IO.File]::ReadAllText('%F_BEFORE%').Trim() } else { '0' }; [decimal]$before = 0; [void][decimal]::TryParse($bRaw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$before); [decimal]$after = [decimal](Get-PSDrive -Name C).Free; [decimal]$delta = if ($before -gt 0 -and $after -gt $before) { $after - $before } else { [decimal]0 }; $tRaw = if (Test-Path '%F_TOT_BYTES%') { [System.IO.File]::ReadAllText('%F_TOT_BYTES%').Trim() } else { '0' }; [decimal]$prevTot = 0; [void][decimal]::TryParse($tRaw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$prevTot); [decimal]$newTot = $prevTot + $delta; $stepStr = if ($delta -le 0) { '0.00 MB' } elseif ($delta -lt 1GB) { '{0:N2} MB' -f ($delta / 1MB) } else { '{0:N2} GB' -f ($delta / 1GB) }; $eqPrev = if (Test-Path '%F_EQ%') { [System.IO.File]::ReadAllText('%F_EQ%').Trim() } else { '' }; $term = \"$stepStr ($env:STEP_LABEL)\"; $eqNew = if ([string]::IsNullOrWhiteSpace($eqPrev)) { $term } else { \"$eqPrev + $term\" }; [System.IO.File]::WriteAllText('%F_STEP_FMT%', $stepStr); [System.IO.File]::WriteAllText('%F_TOT_BYTES%', ([int64]$newTot).ToString()); [System.IO.File]::WriteAllText('%F_EQ%', $eqNew)" >nul 2>&1
if exist "%F_STEP_FMT%" set /p STEP_FREED_FMT=<"%F_STEP_FMT%"
call :LOG %GREEN%"INFO"%GREEN% %GREEN%"!STEP_LABEL! complete. Space freed in this step: !STEP_FREED_FMT!"%GREEN%
exit /b 0

:RECORD_SKIP
set "STEP_LABEL=%~1"
powershell -NoProfile -Command "$eqPrev = if (Test-Path '%F_EQ%') { [System.IO.File]::ReadAllText('%F_EQ%').Trim() } else { '' }; $term = \"0.00 MB ($env:STEP_LABEL - skipped)\"; $eqNew = if ([string]::IsNullOrWhiteSpace($eqPrev)) { $term } else { \"$eqPrev + $term\" }; [System.IO.File]::WriteAllText('%F_EQ%', $eqNew)" >nul 2>&1
call :LOG %RED%"WARN"%RED% %RED%"Skipped !STEP_LABEL!. Space freed in this step: 0.00 MB"%RED%
exit /b 0

:LOG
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

echo %DIM%!TS!%RESET% !LVL_COLOR!%BOLD%!LVL_PAD!%RESET% %MAGENTA%%PID_NUM%%RESET% %DIM%-%RESET% %CYAN%[ main]:%RESET% !MSG!
1>> "%LOGFILE%" echo !TS! !LVL_PAD! %PID_NUM% --- [ main] %LOGGER% : !MSG!
exit /b 0