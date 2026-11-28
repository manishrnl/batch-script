@echo off
title Dev Downloads Organizer
cd /d "%~dp0"
set "self=%~nx0"

:: --- Developer Categories ---
call :m "Code & Scripts" py js ts html css c cpp h java rs go rb php sh ps1 sql md yml yaml json xml
call :m "Configs & Keys" env conf ini cfg properties pem key crt cer
call :m "Databases" db sqlite sqlite3 mdf bak
call :m "VMs & Disk Images" iso ova vhd vhdx
call :m "Archives" zip rar 7z tar gz
call :m "Apps & Installers" exe msi apk
call :m "Logs & Dumps" log dmp
call :m "Documents" pdf doc docx xls xlsx ppt pptx
call :m "Design & Assets" psd ai xd fig svg png jpg jpeg webp
call :m "Media" mp3 wav mp4 mkv avi

:: --- Catch-all for remaining files ---
for %%f in (*) do (
    if /i not "%%~nxf"=="%self%" (
        if /i not "%%~xf"==".crdownload" (
            if /i not "%%~xf"==".part" (
                if /i not "%%~xf"==".tmp" (
                    if not exist "Others" md "Others"
                    if not exist "Others\%%~nxf" move "%%f" "Others\" >nul
                )
            )
        )
    )
)

echo.
echo Done! Your developer downloads folder is now clean and organized.
pause
exit /b

:m
set "d=%~1"
:n
shift
if "%~1"=="" exit /b
if exist "*.%~1" (
    if not exist "%d%" md "%d%"
    for %%f in ("*.%~1") do if not exist "%d%\%%~nxf" move "%%f" "%d%\" >nul
)
goto n