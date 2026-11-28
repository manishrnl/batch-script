@echo off
setlocal EnableDelayedExpansion
title Windows 11 Full Backup, App/Windows Settings & Auto-Installer Suite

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

set "APP_NAME=Win11FullBackupSuite"
set "LOGGER=c.m.w.BackupRestoreRunner"
set "PID_NUM=%random%"

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo %RED%%BOLD%[ERROR] Administrator privileges required! Please right-click and select "Run as administrator".%RESET%
    pause
    exit /b 1
)

for /f "usebackq delims=" %%T in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd_HH-mm'"`) do set "TIMESTAMP=%%T"
if not defined TIMESTAMP set "TIMESTAMP=backup_run"

set "D_TARGET=D:\Full Windows Backup With Apps Settings\Win11 System Backup %TIMESTAMP%"
set "C_TARGET=C:\Full Windows Backup With Apps Settings\Win11 System Backup %TIMESTAMP%"
set "BASE_DIR="

cls
echo %CYAN%%BOLD%================================================================================%RESET%
echo %CYAN%%BOLD%   WINDOWS 11 COMPLETE BACKUP + ZERO-MANUAL-INSTALL RECOVERY SUITE%RESET%
echo %CYAN%%BOLD%================================================================================%RESET%

:: Temporary log in %TEMP% until BASE_DIR is ready
set "LOGFILE=%TEMP%\Win11_Backup_Suite_%TIMESTAMP%.log"
1> "%LOGFILE%" echo ================================================================================
1>> "%LOGFILE%" echo Starting %APP_NAME% [PID %PID_NUM%]

call :LOG "INFO" "[0%%] Starting %APP_NAME% on %COMPUTERNAME% (%USERNAME%) with timestamp %TIMESTAMP%"
call :LOG "INFO" "Selecting destination drive (D: primary, C: fallback) with auto-cleanup..."

if exist "D:\" (
    call :LOG "INFO" "Checking primary target drive [D:\] -> [!D_TARGET!]"
    powershell -NoProfile -Command "$target = [Environment]::GetEnvironmentVariable('D_TARGET'); try { New-Item -ItemType Directory -Force -Path $target | Out-Null; 'OK' } catch { Get-ChildItem -Path 'D:\' -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime, CreationTime | Select-Object -First 5 | ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }; try { New-Item -ItemType Directory -Force -Path $target | Out-Null; 'OK' } catch { 'FAIL' } }" 1> "%TEMP%\prep_status.txt" 2>nul
    set /p STATUS_D=<"%TEMP%\prep_status.txt"
    if /i "!STATUS_D!"=="OK" (
        set "BASE_DIR=!D_TARGET!"
        call :LOG "INFO" "Primary target ready on D:\ -> [!BASE_DIR!]"
    ) else (
        call :LOG "WARN" "Could not prepare backup directory on D:\."
    )
) else (
    call :LOG "WARN" "Drive D:\ not detected; skipping primary drive."
)

if not defined BASE_DIR (
    call :LOG "INFO" "Falling back to secondary target drive [C:\] -> [!C_TARGET!]"
    powershell -NoProfile -Command "$target = [Environment]::GetEnvironmentVariable('C_TARGET'); try { New-Item -ItemType Directory -Force -Path $target | Out-Null; 'OK' } catch { Get-ChildItem -Path 'C:\Full Windows Backup With Apps Settings' -Directory -ErrorAction SilentlyContinue | Sort-Object CreationTime | Select-Object -First 2 | ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }; try { New-Item -ItemType Directory -Force -Path $target | Out-Null; 'OK' } catch { 'FAIL' } }" 1> "%TEMP%\prep_status.txt" 2>nul
    set /p STATUS_C=<"%TEMP%\prep_status.txt"
    if /i "!STATUS_C!"=="OK" (
        set "BASE_DIR=!C_TARGET!"
        call :LOG "INFO" "Fallback target ready on C:\ -> [!BASE_DIR!]"
    )
)

if exist "%TEMP%\prep_status.txt" del "%TEMP%\prep_status.txt" >nul 2>&1

if not defined BASE_DIR (
    call :LOG "ERROR" "Failed to create backup directory on both D:\ and C:\."
    pause
    exit /b 1
)

:: Move log file into BASE_DIR
set "FINAL_LOG=!BASE_DIR!\Win11_Backup_Suite.log"
1>> "%LOGFILE%" echo Migrating log stream to: !FINAL_LOG!
copy /y "%LOGFILE%" "!FINAL_LOG!" >nul 2>&1
if exist "!FINAL_LOG!" (
    del "%LOGFILE%" >nul 2>&1
    set "LOGFILE=!FINAL_LOG!"
)

call :LOG "INFO" "Creating backup subdirectories under [!BASE_DIR!]..."
for %%S in (Apps_Inventory Windows_Settings App_Settings Drivers_Backup Network_And_Keys) do (
    call :LOG "INFO" "Creating folder [%%S]"
    mkdir "!BASE_DIR!\%%S" >nul 2>&1
)

:: ----------------------------------------------------------------------------
:: [0% -> 20%] Installed Apps Inventory + Winget & Choco Auto-Install Lists
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[5%%] Scanning installed applications via winget..."
where winget >nul 2>&1
if %errorlevel% equ 0 (
    call :LOG "INFO" "Exporting winget installed list -> Apps_Inventory\winget_installed_apps.txt"
    winget list --accept-source-agreements 1> "!BASE_DIR!\Apps_Inventory\winget_installed_apps.txt" 2>&1
    call :LOG "INFO" "[10%%] Exporting winget import manifest -> Apps_Inventory\winget_import_manifest.json"
    winget export -o "!BASE_DIR!\Apps_Inventory\winget_import_manifest.json" --accept-source-agreements >nul 2>&1
) else (
    call :LOG "WARN" "winget CLI not found in PATH; skipping winget export."
)

call :LOG "INFO" "[13%%] Scanning Windows Registry uninstall keys for desktop applications..."
powershell -NoProfile -Command "$base = [Environment]::GetEnvironmentVariable('BASE_DIR'); $paths = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'); $apps = Get-ItemProperty $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Select-Object DisplayName, DisplayVersion, Publisher, InstallDate, InstallLocation, QuietUninstallString | Sort-Object DisplayName -Unique; $apps | Export-Csv -Path (Join-Path $base 'Apps_Inventory\all_desktop_apps.csv') -NoTypeInformation -Encoding UTF8; $apps.DisplayName | Out-File -FilePath (Join-Path $base 'Apps_Inventory\app_names_for_auto_install.txt') -Encoding UTF8"
call :LOG "INFO" "Saved desktop apps CSV and auto-install name list."

if exist "C:\ProgramData\chocolatey\bin\choco.exe" (
    call :LOG "INFO" "[16%%] Exporting local Chocolatey packages -> Apps_Inventory\choco_packages.txt"
    powershell -NoProfile -Command "$base = [Environment]::GetEnvironmentVariable('BASE_DIR'); & 'C:\ProgramData\chocolatey\bin\choco.exe' list --local-only --limit-output 2>$null | ForEach-Object { ($_ -split '\|')[0] } | Out-File -FilePath (Join-Path $base 'Apps_Inventory\choco_packages.txt') -Encoding UTF8"
) else (
    call :LOG "INFO" "[16%%] Chocolatey not installed locally; skipping choco list export."
)

call :LOG "INFO" "[18%%] Exporting Microsoft Store (Appx) package inventory..."
powershell -NoProfile -Command "$base = [Environment]::GetEnvironmentVariable('BASE_DIR'); Get-AppxPackage | Select-Object Name, PackageFullName, Version | Sort-Object Name | Export-Csv -Path (Join-Path $base 'Apps_Inventory\microsoft_store_apps.csv') -NoTypeInformation -Encoding UTF8"
call :LOG "INFO" "[20%%] Completed app inventories and auto-install lists."

:: ----------------------------------------------------------------------------
:: [20% -> 45%] Windows 11 Settings, Registry Hives, Env Vars, Wi-Fi & Keys
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[25%%] Exporting Windows 11 registry settings..."
for %%R in (
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer|hkcu_explorer.reg"
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes|hkcu_themes.reg"
    "HKCU\Control Panel\Desktop|hkcu_desktop.reg"
    "HKCU\Control Panel\Keyboard|hkcu_keyboard.reg"
    "HKCU\Control Panel\Mouse|hkcu_mouse.reg"
    "HKCU\Control Panel\International|hkcu_international.reg"
    "HKCU\Environment|hkcu_environment.reg"
    "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment|hklm_environment.reg"
    "HKLM\SYSTEM\CurrentControlSet\Control\Power|hklm_power.reg"
    "HKLM\SOFTWARE\Policies\Microsoft\Windows|hklm_win_policies.reg"
) do (
    for /f "tokens=1,2 delims=|" %%K in ("%%~R") do (
        call :LOG "INFO" "Exporting registry key [%%K] -> Windows_Settings\%%L"
        reg export "%%K" "!BASE_DIR!\Windows_Settings\%%L" /y >nul 2>&1
    )
)

call :LOG "INFO" "[35%%] Exporting HKCU Software and HKLM Uninstall reference hives..."
reg export "HKCU\Software" "!BASE_DIR!\Windows_Settings\hkcu_software_full.reg" /y >nul 2>&1
call :LOG "INFO" "Exported HKCU\Software -> Windows_Settings\hkcu_software_full.reg"
reg export "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" "!BASE_DIR!\Windows_Settings\hklm_uninstall_refs.reg" /y >nul 2>&1
call :LOG "INFO" "Exported HKLM Uninstall refs -> Windows_Settings\hklm_uninstall_refs.reg"

call :LOG "INFO" "[40%%] Exporting systeminfo, OEM product key, and Wi-Fi profiles..."
systeminfo 1> "!BASE_DIR!\Windows_Settings\systeminfo.txt" 2>&1
call :LOG "INFO" "Saved systeminfo -> Windows_Settings\systeminfo.txt"
powershell -NoProfile -Command "$base = [Environment]::GetEnvironmentVariable('BASE_DIR'); $key = (Get-CimInstance -ClassName SoftwareLicensingService -ErrorAction SilentlyContinue).OA3xOriginalProductKey; if (-not $key) { $key = 'Digital License linked to Microsoft Account / Hardware UEFI' }; 'Windows OEM Product Key: ' + $key | Out-File -FilePath (Join-Path $base 'Network_And_Keys\windows_product_key.txt') -Encoding UTF8"
call :LOG "INFO" "Saved product key info -> Network_And_Keys\windows_product_key.txt"
mkdir "!BASE_DIR!\Network_And_Keys\WiFi_Profiles" >nul 2>&1
netsh wlan export profile folder="!BASE_DIR!\Network_And_Keys\WiFi_Profiles" key=clear >nul 2>&1
call :LOG "INFO" "[45%%] Exported Wi-Fi profiles -> Network_And_Keys\WiFi_Profiles"

:: ----------------------------------------------------------------------------
:: [45% -> 65%] Every Installed Application's Settings (Roaming + Local + UWP)
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[50%%] Backing up application settings (excluding heavy cache/temp folders)..."
call :LOG "INFO" "[54%%] Copying AppData\Roaming application configs..."
powershell -NoProfile -Command "$dest = Join-Path ([Environment]::GetEnvironmentVariable('BASE_DIR')) 'App_Settings\Roaming'; $xd = @('Cache','Code Cache','GPUCache','DawnGraphiteCache','DawnWebGPUCache','ShaderCache','GrShaderCache','Crashpad','CrashReports','logs','Logs','Temp','tmp','node_cache','pip','ms-playwright','Service Worker','IndexedDB','WebStorage'); robocopy $env:APPDATA $dest /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /XD $xd | Out-Null"

call :LOG "INFO" "[59%%] Copying AppData\Local application configs..."
powershell -NoProfile -Command "$destRoot = Join-Path ([Environment]::GetEnvironmentVariable('BASE_DIR')) 'App_Settings\Local'; $xd = @('Cache','Code Cache','GPUCache','DawnGraphiteCache','DawnWebGPUCache','ShaderCache','GrShaderCache','Crashpad','CrashReports','logs','Logs','Temp','tmp','node_cache','pip','ms-playwright','Service Worker','IndexedDB','WebStorage'); Get-ChildItem $env:LOCALAPPDATA -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin @('Temp','Microsoft','Packages','Comms','ConnectedDevicesPlatform','CrashDumps','ElevatedDiagnostics','Publishers') } | ForEach-Object { robocopy $_.FullName (Join-Path $destRoot $_.Name) /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /XD $xd | Out-Null }"

call :LOG "INFO" "[62%%] Copying UWP/Store app Settings and LocalState folders..."
powershell -NoProfile -Command "$destRoot = Join-Path ([Environment]::GetEnvironmentVariable('BASE_DIR')) 'App_Settings\Packages'; $xd = @('Cache','Code Cache','GPUCache','DawnGraphiteCache','DawnWebGPUCache','ShaderCache','GrShaderCache','Crashpad','CrashReports','logs','Logs','Temp','tmp','node_cache','pip','ms-playwright','Service Worker','IndexedDB','WebStorage'); Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Packages') -Directory -ErrorAction SilentlyContinue | ForEach-Object { $pkgName = $_.Name; foreach ($sub in @('Settings','LocalState')) { $srcSub = Join-Path $_.FullName $sub; if (Test-Path $srcSub) { robocopy $srcSub (Join-Path (Join-Path $destRoot $pkgName) $sub) /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /XD $xd | Out-Null } } }"
call :LOG "INFO" "[65%%] Completed application settings backup."

:: ----------------------------------------------------------------------------
:: [65% -> 80%] Hardware Drivers Backup
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[70%%] Exporting third-party hardware drivers via DISM -> Drivers_Backup..."
dism /online /export-driver /destination:"!BASE_DIR!\Drivers_Backup" 1> "!BASE_DIR!\Drivers_Backup\driver_export_log.txt" 2>&1
call :LOG "INFO" "[80%%] Completed driver export (exitCode=!errorlevel!)."

:: ----------------------------------------------------------------------------
:: [80% -> 90%] Generate 1_CLICK_RESTORE.bat
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[85%%] Generating 1_CLICK_RESTORE.bat inside [!BASE_DIR!]..."
set "RESTORE_BAT=!BASE_DIR!\1_CLICK_RESTORE.bat"

1> "!RESTORE_BAT!" echo @echo off
1>> "!RESTORE_BAT!" echo setlocal EnableDelayedExpansion
1>> "!RESTORE_BAT!" echo title Windows 11 1-Click Auto-Restore ^& Online App Installer
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo net session ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if %%errorlevel%% neq 0 ^(
1>> "!RESTORE_BAT!" echo     echo [ERROR] Please right-click 1_CLICK_RESTORE.bat and select "Run as administrator".
1>> "!RESTORE_BAT!" echo     pause
1>> "!RESTORE_BAT!" echo     exit /b 1
1>> "!RESTORE_BAT!" echo ^)
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo set "SCRIPT_DIR=%%~dp0"
1>> "!RESTORE_BAT!" echo echo [10%%] Installing hardware drivers...
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%Drivers_Backup\*.inf" pnputil /add-driver "%%SCRIPT_DIR%%Drivers_Backup\*.inf" /subdirs /install
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [25%%] Importing Windows 11 registry settings...
1>> "!RESTORE_BAT!" echo for %%%%F in ^("%%SCRIPT_DIR%%Windows_Settings\hkcu_*.reg"^) do reg import "%%%%F" ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%Windows_Settings\hklm_environment.reg" reg import "%%SCRIPT_DIR%%Windows_Settings\hklm_environment.reg" ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [40%%] Restoring Wi-Fi profiles...
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%Network_And_Keys\WiFi_Profiles\*.xml" for %%%%W in ^("%%SCRIPT_DIR%%Network_And_Keys\WiFi_Profiles\*.xml"^) do netsh wlan add profile filename="%%%%W" ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [55%%] Installing apps from winget manifest...
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%Apps_Inventory\winget_import_manifest.json" ^(
1>> "!RESTORE_BAT!" echo     winget source update ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo     winget import -i "%%SCRIPT_DIR%%Apps_Inventory\winget_import_manifest.json" --ignore-unavailable --accept-package-agreements --accept-source-agreements
1>> "!RESTORE_BAT!" echo ^)
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [72%%] Installing Chocolatey packages if available...
1>> "!RESTORE_BAT!" echo where choco ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if %%errorlevel%% neq 0 powershell -NoProfile -ExecutionPolicy Bypass -Command "Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))" ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%Apps_Inventory\choco_packages.txt" for /f "usebackq delims=" %%%%P in ^("%%SCRIPT_DIR%%Apps_Inventory\choco_packages.txt"^) do if not "%%%%P"=="" choco install %%%%P -y --ignore-checksums ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [85%%] Restoring application settings ^(Roaming, Local, Packages^)...
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%App_Settings\Roaming" robocopy "%%SCRIPT_DIR%%App_Settings\Roaming" "%%APPDATA%%" /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%App_Settings\Local" robocopy "%%SCRIPT_DIR%%App_Settings\Local" "%%LOCALAPPDATA%%" /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo if exist "%%SCRIPT_DIR%%App_Settings\Packages" robocopy "%%SCRIPT_DIR%%App_Settings\Packages" "%%LOCALAPPDATA%%\Packages" /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS ^>nul 2^>^&1
1>> "!RESTORE_BAT!" echo.
1>> "!RESTORE_BAT!" echo echo [100%%] Restore complete! Restart your PC to apply all changes.
1>> "!RESTORE_BAT!" echo pause

call :LOG "INFO" "[90%%] Generated 1_CLICK_RESTORE.bat successfully."

:: ----------------------------------------------------------------------------
:: [90% -> 100%] Compress Backup Folder into ZIP Archive
:: ----------------------------------------------------------------------------
call :LOG "INFO" "[95%%] Compressing backup package into ZIP archive..."
set "ZIP_FILE=!BASE_DIR!.zip"
powershell -NoProfile -Command "$base = [Environment]::GetEnvironmentVariable('BASE_DIR'); $zip = [Environment]::GetEnvironmentVariable('ZIP_FILE'); try { Compress-Archive -Path (Join-Path $base '*') -DestinationPath $zip -Force -ErrorAction Stop; 'ZIP_OK' } catch { $parent = Split-Path $base -Parent; Get-ChildItem -Path $parent -Filter 'Win11 System Backup *' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $base } | Sort-Object LastWriteTime | Select-Object -First 1 | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue; try { Compress-Archive -Path (Join-Path $base '*') -DestinationPath $zip -Force -ErrorAction Stop; 'ZIP_OK' } catch { 'ZIP_FAIL' } }" 1> "%TEMP%\zip_status.txt" 2>nul
set /p ZIP_STATUS=<"%TEMP%\zip_status.txt"
if exist "%TEMP%\zip_status.txt" del "%TEMP%\zip_status.txt" >nul 2>&1

if /i "!ZIP_STATUS!"=="ZIP_OK" (
    call :LOG "INFO" "[100%% COMPLETE] ZIP archive created at: !ZIP_FILE!"
) else (
    call :LOG "WARN" "[100%% COMPLETE] ZIP archive skipped/failed; backup folder available at: !BASE_DIR!"
)

set "CREATE_RP="
set /p CREATE_RP="%YELLOW%Create a Windows System Restore Point now? (Y/N): %RESET%"
if /i "!CREATE_RP!"=="Y" (
    call :LOG "INFO" "Enabling System Restore on C:\ and creating restore point [FullBackup_%TIMESTAMP%]..."
    powershell -NoProfile -Command "Enable-ComputerRestore -Drive 'C:\'; Checkpoint-Computer -Description 'FullBackup_%TIMESTAMP%' -RestorePointType 'MODIFY_SETTINGS'"
    call :LOG "INFO" "System Restore Point creation step finished."
) else (
    call :LOG "INFO" "Skipped creating Windows System Restore Point."
)

call :LOG "INFO" "Backup suite finished. Log file saved at: %LOGFILE%"
pause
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

echo %DIM%!TS!%RESET% !LVL_COLOR!%BOLD%!LVL_PAD!%RESET% %MAGENTA%%PID_NUM%%RESET% %DIM%---%RESET% %CYAN%[           main]%RESET% %GREEN%%LOGGER%%RESET% %BOLD%:%RESET% !MSG!
1>> "%LOGFILE%" echo !TS! !LVL_PAD! %PID_NUM% --- [           main] %LOGGER% : !MSG!
exit /b 0