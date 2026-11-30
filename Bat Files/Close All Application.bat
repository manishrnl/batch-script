@echo off
set "SELF=%~f0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$lines = Get-Content -LiteralPath $env:SELF; $idx = ($lines | Select-String -Pattern '^# --- POWERSHELL START ---$' | Select-Object -First 1).LineNumber; $code = ($lines | Select-Object -Skip $idx) -join [Environment]::NewLine; [scriptblock]::Create($code).Invoke()"
exit

# --- POWERSHELL START ---
$ErrorActionPreference = "Continue"

try {
    # 1. Elevate to Administrator if needed
    if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        $lines = Get-Content -LiteralPath $env:SELF
        $idx = ($lines | Select-String -Pattern '^# --- POWERSHELL START ---$' | Select-Object -First 1).LineNumber
        $code = ($lines | Select-Object -Skip $idx) -join [Environment]::NewLine
        $encoded = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($code))
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded" -Verb RunAs -Wait
        exit
    }

    Add-Type -AssemblyName System.Windows.Forms
    Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WinApi {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
}
"@

    # ---------- Settings ----------
    $fallbackDir = Join-Path ([Environment]::GetFolderPath("Desktop")) "Close Application Data"

    # Never touched at all
    $protected = @("powershell","WindowsTerminal","cmd","conhost","explorer","ApplicationFrameHost",
                   "TextInputHost","SystemSettings","ShellExperienceHost","StartMenuExperienceHost",
                   "SearchHost","LockApp","dwm","csrss","winlogon")

    # Closed, but NOTHING is saved. Use the exact process name shown in the console,
    # or a wildcard like "Zoho*". Names are not case-sensitive.
    $noSave = @(
        # Browsers
        "chrome","msedge","firefox","brave","opera","opera_gx","ulaa","vivaldi","iexplore","waterfox","chromium","arc","tor",
        # Mail
        "outlook","olk","HxOutlook","thunderbird","mailspring","MailClient","mailbird","Zoho*",
        # Chat / meetings
        "ms-teams","Teams","slack","discord","WhatsApp","Telegram","Zoom","Skype","Signal",
        # Media
        "vlc","spotify","wmplayer","Microsoft.Media.Player","Video.UI","itunes","PotPlayerMini64","mpc-hc64",
        # Utilities / system apps
        "Taskmgr","CalculatorApp","SnippingTool","Photos","WindowsCamera","Time","PhoneExperienceHost",
        "WinStore.App","XboxPcApp","Widgets",
        # Launchers / remote tools
        "Steam","EpicGamesLauncher","AnyDesk","TeamViewer"
    )

    # Special "save all" shortcuts (default is Ctrl+S)
    $saveKeys = @{
        "Code"      = @("^k","s")     # VS Code: Ctrl+K S = Save All
        "eclipse"   = @("^+s")        # Eclipse: Save All
        "devenv"    = @("^+s")        # Visual Studio: Save All
        "notepad++" = @("^+s")        # Notepad++: Save All
    }
    $officeApps = @("winword","excel","powerpnt")   # untitled files use F12 (classic Save As dialog)

    # ---------- Helpers ----------
    function Get-OpenApps {
        Get-Process | Where-Object {
            $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" -and
            $_.Id -ne $PID -and ($protected -notcontains $_.ProcessName)
        }
    }

    # True if the process name matches anything in the skip list (supports * wildcards)
    function Test-NoSave([string]$name) {
        foreach ($pattern in $noSave) {
            if ($name -like $pattern) { return $true }
        }
        return $false
    }

    # True if the app is still running AND still has a visible window
    function Test-StillOpen($proc) {
        try {
            $proc.Refresh()
            if ($proc.HasExited) { return $false }
            return ($proc.MainWindowHandle -ne 0)
        } catch { return $false }
    }

    function Get-Foreground {
        $h = [WinApi]::GetForegroundWindow()
        $c = New-Object System.Text.StringBuilder 256
        $t = New-Object System.Text.StringBuilder 256
        [void][WinApi]::GetClassName($h, $c, 256)
        [void][WinApi]::GetWindowText($h, $t, 256)
        [pscustomobject]@{ Handle = $h; Class = $c.ToString(); Title = $t.ToString() }
    }

    function Escape-SendKeys([string]$s) {
        return ($s -replace '([+^%~(){}\[\]])', '{$1}')
    }

    # If a Save As dialog is open, type a path in the fallback folder and confirm.
    function Complete-SaveDialog([string]$appName) {
        $result = $null
        for ($i = 0; $i -lt 8; $i++) {
            Start-Sleep -Milliseconds 1000
            $fg = Get-Foreground
            if ($fg.Class -eq "#32770" -and $fg.Title -match "(?i)save|export") {
                if (-not (Test-Path -LiteralPath $fallbackDir)) {
                    New-Item -ItemType Directory -Path $fallbackDir -Force | Out-Null
                }
                $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
                $file  = Join-Path $fallbackDir "${appName}_$stamp"
                [System.Windows.Forms.SendKeys]::SendWait((Escape-SendKeys $file))
                Start-Sleep -Milliseconds 300
                [System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
                Start-Sleep -Milliseconds 1500
                $result = $file
            } else {
                break
            }
        }
        return $result
    }

    # ---------- Main ----------
    $apps = @(Get-OpenApps)
    if ($apps.Count -eq 0) {
        Write-Host "No open applications found." -ForegroundColor Yellow
        return
    }

    # Save step (skip-list apps are not saved)
    Write-Host "Saving open work..." -ForegroundColor Cyan
    foreach ($app in $apps) {
        $name = $app.ProcessName
        if (Test-NoSave $name) { continue }
        try {
            [WinApi]::ShowWindow($app.MainWindowHandle, 9) | Out-Null
            [WinApi]::SetForegroundWindow($app.MainWindowHandle) | Out-Null
            Start-Sleep -Milliseconds 500

            # Choose the save shortcut
            if ($officeApps -contains $name -and $app.MainWindowTitle -match "^(Document|Book|Presentation)\d+") {
                $keys = @("{F12}")
            } elseif ($saveKeys.ContainsKey($name)) {
                $keys = $saveKeys[$name]
            } else {
                $keys = @("^s")
            }
            foreach ($k in $keys) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds 200 }

            # If a Save As dialog appears, save into the fallback folder
            $savedFile = Complete-SaveDialog $name
            if ($savedFile) {
                Write-Host "  $name : new file saved to Close Application Data" -ForegroundColor Green
            } else {
                Write-Host "  $name : save sent (existing location)" -ForegroundColor DarkGray
            }
        } catch {
            Write-Host "  Could not save $name" -ForegroundColor Yellow
        }
    }

    # Close gracefully (no force kill yet)
    Write-Host "Closing applications..." -ForegroundColor Cyan
    foreach ($app in $apps) { try { $null = $app.CloseMainWindow() } catch {} }
    try { (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.quit() } } catch {}

    # Wait up to 15 seconds, only for apps that can hold your work
    $deadline = (Get-Date).AddSeconds(15)
    do {
        Start-Sleep -Milliseconds 500
        $remaining = @($apps | Where-Object { (Test-StillOpen $_) -and -not (Test-NoSave $_.ProcessName) })
    } while ($remaining.Count -gt 0 -and (Get-Date) -lt $deadline)

    # One more polite close request for anything still open (never force-killed)
    if ($remaining.Count -gt 0) {
        foreach ($app in $remaining) { try { $null = $app.CloseMainWindow() } catch {} }
        Start-Sleep -Seconds 3
    }

    # Force-close leftover "no save needed" apps (they often hide in the tray instead of exiting)
    foreach ($app in @($apps | Where-Object { -not $_.HasExited -and (Test-NoSave $_.ProcessName) })) {
        try { Stop-Process -Id $app.Id -Force -ErrorAction SilentlyContinue } catch {}
    }
    Start-Sleep -Milliseconds 800

    # Re-check: only apps that can hold your work are reported
    $remaining = @($apps | Where-Object { (Test-StillOpen $_) -and -not (Test-NoSave $_.ProcessName) })

    # Only popup: apps that could NOT be closed
    if ($remaining.Count -gt 0) {
        $names = ($remaining | ForEach-Object { " - $($_.ProcessName): $($_.MainWindowTitle)" }) -join "`n"
        Write-Host "`nThese applications were NOT closed (unsaved work or a dialog is waiting):" -ForegroundColor Red
        Write-Host $names -ForegroundColor Red
        $wshell = New-Object -ComObject WScript.Shell
        $null = $wshell.Popup("These applications were NOT closed because they still need to be saved:`n`n$names`n`nPlease save your work in each one manually, then close it.", 0, "Save Required", 48)
        Read-Host "Press Enter to exit" | Out-Null
        return
    }

    Write-Host "All applications closed safely." -ForegroundColor Green
    Start-Sleep -Seconds 1
    Get-Process -Name "WindowsTerminal","cmd" -ErrorAction SilentlyContinue | Stop-Process -ErrorAction SilentlyContinue
    Stop-Process -Id $PID -Force -ErrorAction SilentlyContinue
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host "Press Enter to exit" | Out-Null
}