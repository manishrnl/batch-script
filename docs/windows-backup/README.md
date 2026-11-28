<div align="center">

# 💾 Windows 11 Complete Backup

**Back up applications, selected Windows settings, app data, and drivers for restoration.**

[📜 Open batch script](<../../Bat%20Files/Win%2011%20Complete%20Backup.bat>) · [🏠 Project home](../../README.md)

</div>

🎨 **Shortcut icon:** [View icon file](../../Icons/Backup.ico)

---

## 🎯 Purpose

This is the most comprehensive script in the workspace. It inventories applications, exports Windows settings, backs up application configuration, exports drivers and Wi-Fi profiles, creates a one-click restore script, compresses the package, and optionally creates a Windows restore point.

It is intended to be run as Administrator. The script selects `D:\Full Windows Backup With Apps Settings` as its first destination, then falls back to `C:\Full Windows Backup With Apps Settings` if `D:` is unavailable or cannot be prepared.

## 🔄 Top-level Flow

| 📥 Input                         | 🔧 Processing Stage                                              | 📤 Output                               |
| --------------------------------- | ---------------------------------------------------------------- | --------------------------------------- |
| Administrator session + timestamp | Verify privileges and choose `D:` or `C:`                    | Timestamped backup root                 |
| Installed applications            | Inventory Winget, registry, Chocolatey, and Microsoft Store apps | `Apps_Inventory/`                     |
| Windows configuration             | Export selected registry keys and system information             | `Windows_Settings/`                   |
| Network information               | Export product-key state and Wi-Fi XML profiles                  | `Network_And_Keys/`                   |
| AppData and UWP data              | Copy non-cache configuration folders                             | `App_Settings/`                       |
| Installed drivers                 | Export third-party drivers with DISM                             | `Drivers_Backup/`                     |
| Generated restore instructions    | Build a restore batch file                                       | `1_CLICK_RESTORE.bat`                 |
| Backup package                    | Create a ZIP archive and optionally a restore point              | Timestamped `.zip` and completion log |

## 🔀 Diagram

```mermaid
flowchart TD
    A[Run as Administrator] --> B{Destination available?}
    B -->|D:| C[Create timestamped backup]
    B -->|Fallback| D[Try C:]
    D --> C
    C --> E[Inventory apps and Windows settings]
    E --> F[Copy app settings and export drivers]
    F --> G[Generate 1_CLICK_RESTORE.bat]
    G --> H[Create ZIP archive]
    H --> I{Create restore point?}
    I -->|Yes| J[Create Windows restore point]
    I -->|No| K[Finish]
    J --> K
```

## 📦 Output Table

| 📦 Output | 📍 Location | 📝 What it contains |
|---|---|---|
| Backup folder | `D:\Full Windows Backup With Apps Settings\Win11 System Backup <timestamp>\` or the `C:` fallback | Inventory, settings, app data, drivers, keys/Wi-Fi profiles, restore script, and log |
| ZIP archive | Beside the backup folder, named `Win11 System Backup <timestamp>.zip` | Compressed copy of the backup folder contents |
| Restore script | `<backup folder>\1_CLICK_RESTORE.bat` | Automated driver, selected registry, Wi-Fi, app, and settings restore workflow |
| Run log | `<backup folder>\Win11_Backup_Suite.log` | Progress and warnings for the backup run |

## 🔍 Detailed Stages

### 1. 🛡️ Privilege check and destination selection

The script uses `net session` to verify Administrator access. If privileges are missing, it stops immediately and asks the user to restart it from an elevated context.

It creates a timestamp using `Get-Date -Format yyyy-MM-dd_HH-mm`. The target hierarchy is:

```text
D:\Full Windows Backup With Apps Settings\
  Win11 System Backup yyyy-MM-dd_HH-mm\
    Apps_Inventory\
    Windows_Settings\
    App_Settings\
    Drivers_Backup\
    Network_And_Keys\
    1_CLICK_RESTORE.bat
```

If `D:` cannot be prepared, the script tries the matching `C:` location.

> **⚠️ Review before running:** the current script's failure handlers can delete up to five oldest top-level entries from `D:\` when it cannot create the primary target; up to two older matching backup folders when preparing the `C:` fallback; and the oldest *other* matching backup folder if ZIP compression fails. These are destructive cleanup paths. Do not run it with valuable data on the destination until these handlers have been reviewed and made safe.

### 2. 📦 Application inventory

The script collects multiple application sources:

| 🔎 Source                       | 📄 File or Data                    | ♻️ Restore/Reuse Value                                        |
| ------------------------------- | ---------------------------------- | ------------------------------------------------------------- |
| Winget CLI                      | `winget_installed_apps.txt`      | Human-readable installed package list                         |
| Winget export                   | `winget_import_manifest.json`    | Direct import by the generated restore script                 |
| Desktop registry uninstall keys | `all_desktop_apps.csv`           | Detailed display name, version, publisher, date, and location |
| Registry-derived names          | `app_names_for_auto_install.txt` | Supplemental app-name data                                    |
| Chocolatey                      | `choco_packages.txt`             | Locally installed package IDs                                 |
| Microsoft Store/Appx            | `microsoft_store_apps.csv`       | Package name, full name, and version                          |

### 3. 🪟 Windows settings export

The script exports selected registry hives and system configuration:

- Explorer, themes, desktop, keyboard, mouse, and international settings;
- HKCU environment variables;
- HKLM environment, power, Windows policy, software, and uninstall references;
- `systeminfo.txt`; and
- Windows OEM/product-key status or digital-license information.

It also exports Wi-Fi profiles with their keys into `Network_And_Keys\WiFi_Profiles`.

### 4. ⚙️ Application settings backup

The script copies:

- `AppData\Roaming` into `App_Settings\Roaming`;
- selected `AppData\Local` application folders into `App_Settings\Local`; and
- `Settings` and `LocalState` from UWP packages into `App_Settings\Packages`.

Cache-heavy directories such as `Cache`, `Code Cache`, GPU caches, Shader caches, logs, temp folders, browser storage, and Playwright directories are excluded.

### 5. 🧩 Hardware driver export

The script runs:

```bat
dism /online /export-driver /destination:<backup>\Drivers_Backup
```

The DISM output is redirected to `Drivers_Backup\driver_export_log.txt`.

### 6. ♻️ Generated one-click restore

The script dynamically writes `1_CLICK_RESTORE.bat` next to the backup data. That generated script:

1. requires Administrator privileges;
2. installs exported INF drivers with PnPUtil;
3. imports `HKCU` registry exports and the HKLM environment export;
4. restores saved Wi-Fi profiles;
5. imports the Winget manifest;
6. installs Chocolatey packages if the package list exists;
7. restores Roaming, Local, and UWP application settings with Robocopy; and
8. instructs the user to restart Windows.

### 7. 🗜️ ZIP compression and restore point

The script compresses the backup folder contents into a ZIP beside the folder. If compression fails, it leaves the complete uncompressed backup available. It also prompts for optional creation of a Windows restore point named `FullBackup_<timestamp>`.

## ♻️ Generated Restore Flow

| Phase | Mechanism       | Result                               |
| ----- | --------------- | ------------------------------------ |
| 10%   | PnPUtil         | Third-party drivers installed        |
| 25%   | Registry import | Selected Windows settings restored   |
| 40%   | Netsh WLAN      | Wi-Fi profiles restored              |
| 55%   | Winget import   | Applications installed from manifest |
| 72%   | Chocolatey      | Package-list applications installed  |
| 85%   | Robocopy        | Application settings restored        |
| 100%  | User action     | PC restart and validation            |

## 📝 Logging

The initial log is stored in `%TEMP%`. After the backup destination is created, the script copies the log to:

```text
<backup root>\Win11_Backup_Suite.log
```

The console and log use Spring Boot-style message levels and a random run ID.

## ⚠️ Important Warnings

- A backup may include secrets, browser/application state, Wi-Fi credentials, and private configuration.
- Registry restore and app-setting restore can overwrite newer settings.
- The script does not guarantee that every desktop application can be reinstalled or that Store apps can be restored correctly.
- Restarting after restore is strongly recommended.
