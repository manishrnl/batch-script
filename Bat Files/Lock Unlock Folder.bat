@echo off
setlocal enabledelayedexpansion
title Secure Folder Locker [Spring Boot Log Style]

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
set "BRIGHT_BLUE=%ESC%[94m"
set "BRIGHT_GREEN=%ESC%[92m"
set "BRIGHT_CYAN=%ESC%[96m"

set "APP_NAME=SecureFolderLocker"
set "LOGGER=c.m.w.FolderLockerRunner"
set "PID_NUM=%random%"
set "LOGFILE=%~dp0folder-locker.log"

:: ==============================================================================
:: CONFIGURATION SETTINGS
:: ==============================================================================
set "STORED_HASH=9D7C1042110D2FF0888F99C34BB2EDD4F78EF6562702088CC2076A935E37A679"

:: >>> CUSTOMIZE YOUR PASSWORD HINT HERE <<<
set "PASSWORD_HINT=mew"

set "FOLDER_NAME=Private"
set "LOCKER_NAME=Locker"

1>> "%LOGFILE%" echo ================================================================================
call :LOG "INFO" "Starting %APP_NAME% on %COMPUTERNAME% (%USERNAME%)"
call :LOG "INFO" "Target folder=[%FOLDER_NAME%], hidden locker=[%LOCKER_NAME%]"

:: ==============================================================================
:: CHECK CURRENT FOLDER STATE (STRICT SAFE ROUTING)
:: ==============================================================================
if exist "%LOCKER_NAME%" (
    call :LOG "INFO" "Detected locked folder [%LOCKER_NAME%]. Routing to UNLOCK_PROMPT."
    goto UNLOCK_PROMPT
)
if exist "%FOLDER_NAME%" (
    call :LOG "INFO" "Detected unlocked folder [%FOLDER_NAME%]. Routing to LOCK_PROMPT."
    goto LOCK_PROMPT
)

call :LOG "WARN" "Neither [%LOCKER_NAME%] nor [%FOLDER_NAME%] exists. Routing to CHECK_AND_CREATE."
goto CHECK_AND_CREATE

:: ==============================================================================
:: LOCKING WORKFLOW
:: ==============================================================================
:LOCK_PROMPT
echo %CYAN%--------------------------------------------------------------------------------%RESET%
call :LOG "WARN" "Folder [%FOLDER_NAME%] is currently visible and unprotected."
echo %CYAN%--------------------------------------------------------------------------------%RESET%
set "cho="
set /p "cho=%YELLOW%Do you want to lock and hide [%FOLDER_NAME%] now? (Y/N): %BRIGHT_CYAN%"
echo %RESET%
if /i "!cho!"=="Y" goto EXECUTE_LOCK
if /i "!cho!"=="N" (
    call :LOG "INFO" "User chose not to lock [%FOLDER_NAME%]."
    goto END_SCRIPT
)
call :LOG "WARN" "Invalid selection [!cho!]. Please enter Y or N."
goto LOCK_PROMPT

:EXECUTE_LOCK
call :LOG "INFO" "Renaming [%FOLDER_NAME%] -> [%LOCKER_NAME%]..."
ren "%FOLDER_NAME%" "%LOCKER_NAME%"
if errorlevel 1 (
    call :LOG "ERROR" "Failed to rename [%FOLDER_NAME%] to [%LOCKER_NAME%]. Check if files are open in Explorer or another app."
    goto END_SCRIPT
)
call :LOG "INFO" "Applying hidden (+h) and system (+s) attributes to [%LOCKER_NAME%]..."
attrib +h +s "%LOCKER_NAME%"
call :LOG "INFO" "Folder [%LOCKER_NAME%] is now locked and hidden."
goto END_SCRIPT

:: ==============================================================================
:: UNLOCKING WORKFLOW
:: ==============================================================================
:UNLOCK_PROMPT
cls
echo %CYAN%--------------------------------------------------------------------------------%RESET%
call :LOG "WARN" "Protected locker [%LOCKER_NAME%] is LOCKED. Authentication required."
echo %YELLOW%  * Hint    : %BRIGHT_GREEN%%PASSWORD_HINT%%RESET%
echo %YELLOW%  * Warning : Passwords CANNOT be recovered if forgotten (files remain safe).%RESET%
echo %CYAN%--------------------------------------------------------------------------------%RESET%

set "pass="
set /p "pass=%CYAN%Enter password (or type 'RESET' to change password): %BRIGHT_GREEN%"
echo %RESET%

if /i "!pass!"=="RESET" (
    call :LOG "INFO" "User requested password reset workflow."
    goto RESET_PASSWORD
)

call :LOG "INFO" "Computing SHA-256 hash for entered password..."
set "ENTERED_HASH="
for /f "usebackq tokens=*" %%A in (`powershell -NoProfile -Command "$p = [Environment]::GetEnvironmentVariable('pass'); if ($null -eq $p) { $p = '' }; $bytes = [System.Text.Encoding]::UTF8.GetBytes($p); $ms = [System.IO.MemoryStream]::new($bytes); (Get-FileHash -InputStream $ms -Algorithm SHA256).Hash"`) do set "ENTERED_HASH=%%A"

if /i "!ENTERED_HASH!"=="%STORED_HASH%" (
    call :LOG "INFO" "Password hash verified. Access granted."
    if exist "%LOCKER_NAME%" (
        call :LOG "INFO" "Removing hidden and system attributes from [%LOCKER_NAME%]..."
        attrib -h -s "%LOCKER_NAME%"
        call :LOG "INFO" "Renaming [%LOCKER_NAME%] -> [%FOLDER_NAME%]..."
        ren "%LOCKER_NAME%" "%FOLDER_NAME%"
    )
    call :LOG "INFO" "Folder [%FOLDER_NAME%] unlocked and visible."
    goto END_SCRIPT
)

call :LOG "ERROR" "Incorrect password! Access denied."
goto END_SCRIPT

:: ==============================================================================
:: INITIAL SETUP WITH SAFE FOLDER PRESENCE CHECK
:: ==============================================================================
:CHECK_AND_CREATE
if exist "%FOLDER_NAME%" goto END_SCRIPT
if exist "%LOCKER_NAME%" goto END_SCRIPT

call :LOG "INFO" "Creating initial folder [%FOLDER_NAME%]..."
md "%FOLDER_NAME%"
if errorlevel 1 (
    call :LOG "ERROR" "Failed to create folder [%FOLDER_NAME%]."
    goto END_SCRIPT
)

call :LOG "INFO" "Initialization complete. Folder [%FOLDER_NAME%] created."
echo %CYAN%--------------------------------------------------------------------------------%RESET%
echo %BRIGHT_GREEN%  1. Move confidential files into [%FOLDER_NAME%].%RESET%
echo %BRIGHT_GREEN%  2. Run this script again to lock and hide it.%RESET%
echo %CYAN%--------------------------------------------------------------------------------%RESET%
goto END_SCRIPT

:: ==============================================================================
:: PASSWORD RESET WIZARD (AUTO-UPDATES HASH & HINT)
:: ==============================================================================
:RESET_PASSWORD
echo %CYAN%--------------------------------------------------------------------------------%RESET%
call :LOG "INFO" "PASSWORD RESET WIZARD started."
echo %CYAN%--------------------------------------------------------------------------------%RESET%
set "oldpass="
set /p "oldpass=%YELLOW%Enter your OLD password to authorize reset: %BRIGHT_CYAN%"
echo %RESET%

call :LOG "INFO" "Verifying old password hash..."
set "CHECK_HASH="
for /f "usebackq tokens=*" %%A in (`powershell -NoProfile -Command "$p = [Environment]::GetEnvironmentVariable('oldpass'); if ($null -eq $p) { $p = '' }; $bytes = [System.Text.Encoding]::UTF8.GetBytes($p); $ms = [System.IO.MemoryStream]::new($bytes); (Get-FileHash -InputStream $ms -Algorithm SHA256).Hash"`) do set "CHECK_HASH=%%A"

if /i not "!CHECK_HASH!"=="%STORED_HASH%" (
    call :LOG "ERROR" "Incorrect old password. Reset cancelled for security."
    echo %BRIGHT_CYAN%Press any key to exit...%RESET%
    pause >nul
    goto END_SCRIPT
)

set "newpass="
set "newhint="
set /p "newpass=%BRIGHT_GREEN%Enter your NEW password: %BRIGHT_CYAN%"
echo %RESET%
set /p "newhint=%BRIGHT_CYAN%Enter a NEW hint for your password: %BRIGHT_GREEN%"
echo %RESET%

call :LOG "INFO" "Generating new SHA-256 password hash..."
set "NEW_HASH="
for /f "usebackq tokens=*" %%A in (`powershell -NoProfile -Command "$p = [Environment]::GetEnvironmentVariable('newpass'); if ($null -eq $p) { $p = '' }; $bytes = [System.Text.Encoding]::UTF8.GetBytes($p); $ms = [System.IO.MemoryStream]::new($bytes); (Get-FileHash -InputStream $ms -Algorithm SHA256).Hash"`) do set "NEW_HASH=%%A"

call :LOG "INFO" "Updating STORED_HASH and PASSWORD_HINT in script file..."
powershell -NoProfile -Command "$scriptPath = '%~f0'; $newHash = [Environment]::GetEnvironmentVariable('NEW_HASH'); $newHint = [Environment]::GetEnvironmentVariable('newhint'); $content = Get-Content -Path $scriptPath -Raw; $content = $content -replace 'set \"STORED_HASH=[^\"]*\"', ('set \"STORED_HASH=' + $newHash + '\"'); $content = $content -replace 'set \"PASSWORD_HINT=[^\"]*\"', ('set \"PASSWORD_HINT=' + $newHint + '\"'); Set-Content -Path $scriptPath -Value $content -NoNewline"

call :LOG "INFO" "Password and hint updated and saved successfully."
echo %BRIGHT_CYAN%Press any key to continue...%RESET%
pause >nul
goto END_SCRIPT

:: ==============================================================================
:: EXIT
:: ==============================================================================
:END_SCRIPT
call :LOG "INFO" "Exiting %APP_NAME%. Log written to: %LOGFILE%"
echo %BRIGHT_GREEN%Press any key to exit...%RESET%
pause >nul
exit /b 0

:LOG
set "LVL=%~1"
set "MSG=%~2"
set "TS=%date% %time%"
set "LVL_COLOR=%GREEN%"
set "MSG_COLOR=%BRIGHT_BLUE%"
set "LVL_PAD= INFO"

if /i "!LVL!"=="WARN" (
    set "LVL_COLOR=%YELLOW%"
    set "MSG_COLOR=%YELLOW%"
    set "LVL_PAD= WARN"
)
if /i "!LVL!"=="ERROR" (
    set "LVL_COLOR=%RED%%BOLD%"
    set "MSG_COLOR=%RED%%BOLD%"
    set "LVL_PAD=ERROR"
)

echo %DIM%!TS!%RESET% !LVL_COLOR!%BOLD%!LVL_PAD!%RESET% %MAGENTA%%PID_NUM%%RESET% %DIM%-%RESET% %CYAN%[  main] :%YELLOW%!MSG_COLOR!!MSG!%YELLOW%
1>> "%LOGFILE%" echo !TS! !LVL_PAD! %PID_NUM% - [ main] : %RESET%%YELLOW%!MSG!%YELLOW%
exit /b 0



