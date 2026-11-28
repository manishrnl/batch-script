# 🧰 Configs and Keys Workspace

This workspace is a Windows automation toolkit for:

- creating a complete Windows 11 backup and generated restore package;
- updating applications installed through Windows Package Manager;
- hiding a folder behind SHA-256 password verification;
- removing temporary, cache, update, and package-manager files; and
- organizing developer downloads into category folders.

All scripts are designed for Windows 11 and rely on standard Windows utilities or PowerShell.

---

## 🧭 Navigable Index

### 🗂️ Project Structure

- [Directory Map](#section-directory-map)
- [Shared Technologies](#section-shared-technologies)
- [General Safety Notes](#section-general-safety)

### Batch Scripts

1. [File Organizer by Folder](#script-1-file-organizer)
2. [Full System Cleanup](#script-2-system-cleanup)
3. [Lock Unlock Folder](#script-3-folder-locker)
4. [Update All Programs](#script-4-app-updater)
5. [Windows 11 Complete Backup](#script-5-windows-backup)

### Additional Reference

- [Quick Start](#section-quick-start)
- [Output and Log Locations](#section-output-locations)
- [Troubleshooting](#section-troubleshooting)

---

<a id="section-directory-map"></a>
## 📁 Directory Map

| Path           | Purpose                                                                                        |
| -------------- | ---------------------------------------------------------------------------------------------- |
| `Bat Files/` | Main executable `.bat` scripts and their desktop/Start-menu shortcuts.                       |
| `Icons/`     | Icons intended for shortcut customisation.                                                     |
| `Keys/`      | Environment and secret configuration files. This README does not print their contents.         |
| `.gitignore` | Prevents environment files, keys, logs, IDE state, and Windows shortcuts from being committed. |
| `README.md`  | Project documentation.                                                                         |

Shortcuts with a `.lnk` suffix provide convenient launch entries for the related scripts. The actual implementation is in the `.bat` files inside `Bat Files/`.

---

<a id="section-shared-technologies"></a>
## 🧩 Shared Technologies

| Technology                 | Used For                                                                                       |
| -------------------------- | ---------------------------------------------------------------------------------------------- |
| Windows CMD / batch labels | Interactive workflows, variables, loops, and script routing.                                   |
| PowerShell                 | JSON/CSV export, registry access, hashing, compression, service control, and file measurement. |
| ANSI escape sequences      | Coloured console output and Spring Boot-style status logging.                                  |
| Winget                     | Application inventory and upgrades.                                                            |
| Chocolatey                 | Optional package inventory and restore support.                                                |
| Registry (`reg`)         | Exporting and importing Windows and application settings.                                      |
| DISM / PnPUtil             | Exporting and restoring hardware drivers and cleaning the Windows component store.             |
| Robocopy                   | Mirroring application configuration folders.                                                   |

---

<a id="section-general-safety"></a>
## ⚠️ General Safety Notes

- Backups and cleanup operations can contain or remove user data. Review the target and step before running.
- Several scripts require an Administrator command session or prompt the user to restart as Administrator.
- Never commit files from `Keys/`, `.env` files, exported Wi-Fi profiles, product-key information, or password-related backups.
- The locker script **hides** a folder; it does not encrypt the contents. Anyone with sufficient filesystem access or recovery tooling may reach hidden data.
- The backup script exports sensitive information, including Wi-Fi profiles with clear keys and exported application settings. Store the resulting archive on protected media.
- Cleanup can stop and restart Windows services and permanently remove caches. It is not designed to remove source-code projects, bookmarks, or saved browser credentials.
- **Backup destination cleanup warning:** when destination creation or ZIP compression fails, the backup script contains fallback cleanup that can delete older files/folders. Read the destination warnings in the backup section before running it.

---

<a id="script-5-windows-backup"></a>
## 5. 💾 Windows 11 Complete Backup

**Script:** [`Bat Files/Win 11 Complete Backup.bat`](<Bat%20Files/Win%2011%20Complete%20Backup.bat>)

**Icon:** [`Icons/Backup.ico`](Icons/Backup.ico)

### Purpose

This is the most comprehensive script in the workspace. It inventories applications, exports Windows settings, backs up application configuration, exports drivers and Wi-Fi profiles, creates a one-click restore script, compresses the package, and optionally creates a Windows restore point.

It is intended to be run as Administrator. The script selects `D:\Full Windows Backup With Apps Settings` as its first destination, then falls back to `C:\Full Windows Backup With Apps Settings` if `D:` is unavailable or cannot be prepared.

### Top-level Flow

| Input                             | Processing Stage                                                 | Output                                  |
| --------------------------------- | ---------------------------------------------------------------- | --------------------------------------- |
| Administrator session + timestamp | Verify privileges and choose `D:` or `C:`                    | Timestamped backup root                 |
| Installed applications            | Inventory Winget, registry, Chocolatey, and Microsoft Store apps | `Apps_Inventory/`                     |
| Windows configuration             | Export selected registry keys and system information             | `Windows_Settings/`                   |
| Network information               | Export product-key state and Wi-Fi XML profiles                  | `Network_And_Keys/`                   |
| AppData and UWP data              | Copy non-cache configuration folders                             | `App_Settings/`                       |
| Installed drivers                 | Export third-party drivers with DISM                             | `Drivers_Backup/`                     |
| Generated restore instructions    | Build a restore batch file                                       | `1_CLICK_RESTORE.bat`                 |
| Backup package                    | Create a ZIP archive and optionally a restore point              | Timestamped `.zip` and completion log |

### 🔀 Diagram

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

### 📦 Output Table

| Output | Location | What it contains |
|---|---|---|
| Backup folder | `D:\Full Windows Backup With Apps Settings\Win11 System Backup <timestamp>\` or the `C:` fallback | Inventory, settings, app data, drivers, keys/Wi-Fi profiles, restore script, and log |
| ZIP archive | Beside the backup folder, named `Win11 System Backup <timestamp>.zip` | Compressed copy of the backup folder contents |
| Restore script | `<backup folder>\1_CLICK_RESTORE.bat` | Automated driver, selected registry, Wi-Fi, app, and settings restore workflow |
| Run log | `<backup folder>\Win11_Backup_Suite.log` | Progress and warnings for the backup run |

### Detailed Stages

#### 1. Privilege check and destination selection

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

#### 2. Application inventory

The script collects multiple application sources:

| Source                          | File or Data                       | Restore/Reuse Value                                           |
| ------------------------------- | ---------------------------------- | ------------------------------------------------------------- |
| Winget CLI                      | `winget_installed_apps.txt`      | Human-readable installed package list                         |
| Winget export                   | `winget_import_manifest.json`    | Direct import by the generated restore script                 |
| Desktop registry uninstall keys | `all_desktop_apps.csv`           | Detailed display name, version, publisher, date, and location |
| Registry-derived names          | `app_names_for_auto_install.txt` | Supplemental app-name data                                    |
| Chocolatey                      | `choco_packages.txt`             | Locally installed package IDs                                 |
| Microsoft Store/Appx            | `microsoft_store_apps.csv`       | Package name, full name, and version                          |

#### 3. Windows settings export

The script exports selected registry hives and system configuration:

- Explorer, themes, desktop, keyboard, mouse, and international settings;
- HKCU environment variables;
- HKLM environment, power, Windows policy, software, and uninstall references;
- `systeminfo.txt`; and
- Windows OEM/product-key status or digital-license information.

It also exports Wi-Fi profiles with their keys into `Network_And_Keys\WiFi_Profiles`.

#### 4. Application settings backup

The script copies:

- `AppData\Roaming` into `App_Settings\Roaming`;
- selected `AppData\Local` application folders into `App_Settings\Local`; and
- `Settings` and `LocalState` from UWP packages into `App_Settings\Packages`.

Cache-heavy directories such as `Cache`, `Code Cache`, GPU caches, Shader caches, logs, temp folders, browser storage, and Playwright directories are excluded.

#### 5. Hardware driver export

The script runs:

```bat
dism /online /export-driver /destination:<backup>\Drivers_Backup
```

The DISM output is redirected to `Drivers_Backup\driver_export_log.txt`.

#### 6. Generated one-click restore

The script dynamically writes `1_CLICK_RESTORE.bat` next to the backup data. That generated script:

1. requires Administrator privileges;
2. installs exported INF drivers with PnPUtil;
3. imports `HKCU` registry exports and the HKLM environment export;
4. restores saved Wi-Fi profiles;
5. imports the Winget manifest;
6. installs Chocolatey packages if the package list exists;
7. restores Roaming, Local, and UWP application settings with Robocopy; and
8. instructs the user to restart Windows.

#### 7. ZIP compression and restore point

The script compresses the backup folder contents into a ZIP beside the folder. If compression fails, it leaves the complete uncompressed backup available. It also prompts for optional creation of a Windows restore point named `FullBackup_<timestamp>`.

### Generated Restore Flow

| Phase | Mechanism       | Result                               |
| ----- | --------------- | ------------------------------------ |
| 10%   | PnPUtil         | Third-party drivers installed        |
| 25%   | Registry import | Selected Windows settings restored   |
| 40%   | Netsh WLAN      | Wi-Fi profiles restored              |
| 55%   | Winget import   | Applications installed from manifest |
| 72%   | Chocolatey      | Package-list applications installed  |
| 85%   | Robocopy        | Application settings restored        |
| 100%  | User action     | PC restart and validation            |

### Logging

The initial log is stored in `%TEMP%`. After the backup destination is created, the script copies the log to:

```text
<backup root>\Win11_Backup_Suite.log
```

The console and log use Spring Boot-style message levels and a random run ID.

### Important Warnings

- A backup may include secrets, browser/application state, Wi-Fi credentials, and private configuration.
- Registry restore and app-setting restore can overwrite newer settings.
- The script does not guarantee that every desktop application can be reinstalled or that Store apps can be restored correctly.
- Restarting after restore is strongly recommended.

---

<a id="script-4-app-updater"></a>
## 4. 🔄 Update All Programs

**Script:** [`Bat Files/Update All Programs.bat`](<Bat%20Files/Update%20All%20Programs.bat>)

### Purpose

This script refreshes Winget sources, scans for application upgrades, lets the user temporarily skip selected package IDs, upgrades all discovered Winget packages, and removes the temporary pins afterward.

When launched without `--persistent`, the script reopens itself through `cmd /k`; closing the window therefore requires no special cleanup.

### Update Flow

| Input                       | Processing Stage                           | Output                                     |
| --------------------------- | ------------------------------------------ | ------------------------------------------ |
| Winget availability         | Run `where winget`                       | Continue or stop with an error             |
| Winget sources              | `winget source update`                   | Refreshed package metadata                 |
| Installed package set       | `winget upgrade --include-unknown`       | Upgrade scan displayed and logged          |
| Comma-separated package IDs | Pin selected IDs temporarily               | Skip list applied                          |
| User confirmation           | `winget upgrade --all --include-unknown` | Upgrade command executed                   |
| Skip package IDs            | Attempt to remove the listed pins afterward | Pre-existing pins for those IDs may also be removed |

The cleanup does not distinguish newly created pins from pins that were already present.

### 🔀 Diagram

```mermaid
flowchart TD
    A[Launch persistent CMD] --> B{Winget available?}
    B -->|No| C[Log error and exit]
    B -->|Yes| D[Refresh package sources]
    D --> E[Scan available upgrades]
    E --> F[Enter package IDs to skip]
    F --> G[Temporarily pin skip IDs]
    G --> H[Confirm and run upgrades]
    H --> I[Remove temporary pins]
    I --> J[Review log and close console]
```

### 📦 Output Table

| Output | Location | What to expect |
|---|---|---|
| Upgrade log | `Bat Files\winget-update.log` | Source refresh, scan output, upgrade messages, warnings, and exit status |
| Updated applications | Installed application locations | Winget-managed packages may be upgraded; installers can require network access or further prompts |
| Pin changes | Winget pin configuration | The script attempts to remove the IDs in the skip list after upgrading; if an ID was already pinned before the run, its existing pin may also be removed |

### Detailed Behavior

#### 1. Persistent console wrapper

The script accepts `--persistent` for internal use. On first launch, it starts a new `cmd /k` session and calls itself with that parameter. This keeps results visible instead of closing the window immediately.

#### 2. Source refresh

The script runs a Winget source update and logs every returned line. A source-update error does not automatically stop the process; the script continues with cached or available sources.

#### 3. Upgrade scan

The scan includes unknown-version packages:

```bat
winget upgrade --include-unknown --accept-source-agreements
```

The Winget table is shown on the console and written to `winget-update.log`.

#### 4. Skip selection

The user enters comma-separated package IDs, for example:

```text
Microsoft.AppInstaller, Google.Chrome
```

The script converts the comma-separated value into separate tokens and adds temporary `winget pin add --id "<id>" --force` entries. It treats exact IDs as important because an approximate or blank package ID can fail.

Microsoft.AppInstaller and Microsoft.WindowsTerminal are specifically highlighted as useful skip candidates because they can affect the console or installer environment.

#### 5. Upgrade execution

After a pause for confirmation, it executes:

```bat
winget upgrade --all --include-unknown --source winget --accept-source-agreements --accept-package-agreements
```

The script warns about possible network, permission, or installer failures but does not silently assume success.

#### 6. Pin cleanup

The script tries to unpin every package ID in the skip list after upgrading. It does not first record which IDs were already pinned, so a pre-existing pin for a listed ID may be removed too. If the script is interrupted before cleanup, pins may remain; review them with:

```bat
winget pin list
```

### Log Location

The log is written beside the script:

```text
Bat Files\winget-update.log
```

---

<a id="script-3-folder-locker"></a>
## 3. 🔐 Lock Unlock Folder

**Script:** [`Bat Files/Lock Unlock Folder.bat`](<Bat%20Files/Lock%20Unlock%20Folder.bat>)

### Purpose

This script manages two folder names in the CMD **current working directory** at launch (not necessarily the folder containing the `.bat` file):

| State    | Folder Name | Attributes                   |
| -------- | ----------- | ---------------------------- |
| Unlocked | `Private` | Normal; visible              |
| Locked   | `Locker`  | Hidden and system attributes |

The password is stored in the script as a SHA-256 hash, not as plain text. The stored hash can be replaced by the built-in reset workflow.

> **Security limitation:** Hidden/system attributes are visibility controls, not encryption. Do not use this script as the only protection for highly sensitive data.

### Locker State Flow

| Current State | Detected Condition    | Route                      |
| ------------- | --------------------- | -------------------------- |
| Locked        | `Locker` exists     | Password and unlock prompt |
| Unlocked      | `Private` exists    | Lock confirmation          |
| Missing       | Neither folder exists | Create `Private`         |

### 🔀 Diagram

```mermaid
flowchart TD
    A[Run script] --> B{Which folder exists?}
    B -->|Neither| C[Create Private folder]
    B -->|Private| D[Ask whether to lock]
    D -->|Yes| E[Rename to Locker and hide]
    D -->|No| F[Exit]
    B -->|Locker| G[Ask for password or RESET]
    G -->|Hash matches| H[Unhide and rename to Private]
    G -->|Hash fails| I[Leave Locker unchanged]
    G -->|RESET| J[Verify old password]
    J -->|Valid| K[Update stored hash and hint]
    J -->|Invalid| I
```

### 📦 Output Table

| Output | Location | What to expect |
|---|---|---|
| Unlocked folder | Current working directory as `Private\` | User files are visible and accessible |
| Locked folder | Current working directory as `Locker\` | Same folder renamed and marked hidden/system; contents are not encrypted |
| Run log | Beside the `.bat` file as `folder-locker.log` | State transitions and authentication results; no password plaintext |
| Updated password configuration | Inside the `.bat` file | Successful reset updates `STORED_HASH` and `PASSWORD_HINT` |

### Lock Workflow

| Input                       | Action                           | Output                           |
| --------------------------- | -------------------------------- | -------------------------------- |
| Existing `Private` folder | Ask Y/N                          | Continue or exit                 |
| Y                           | Rename `Private` to `Locker` | Hidden name change               |
| Hidden/system attributes    | Run `attrib +h +s Locker`      | Folder hidden                    |
| Rename or attribute failure | Log error                        | Folder left in recoverable state |

The script validates the rename result with `errorlevel`.

### Unlock Workflow

| Input        | Processing                                                        | Result                             |
| ------------ | ----------------------------------------------------------------- | ---------------------------------- |
| Password     | UTF-8 encode and calculate SHA-256                                | 64-character hash                  |
| Entered hash | Compare case-insensitively with `STORED_HASH`                   | Match or denial                    |
| Match        | Remove hidden/system attributes; rename `Locker` to `Private` | Folder restored                    |
| Mismatch     | Log denial                                                        | Folder remains locked              |
| `RESET`    | Start reset wizard                                                | Old password verification required |

### Initial Setup

If neither folder exists, the script creates `Private` and gives instructions to place files inside it before running the script again.

### Password Reset Flow

| Step                | Requirement                             | Protection                         |
| ------------------- | --------------------------------------- | ---------------------------------- |
| Request reset       | Type `RESET` at unlock prompt         | Prevents casual password discovery |
| Verify old password | Hash and compare with stored hash       | Requires current credential        |
| Enter new password  | Hash with SHA-256                       | Plain text is not saved            |
| Enter new hint      | Update `PASSWORD_HINT`                | Hint stored only as reminder text  |
| Update script       | PowerShell replaces hash and hint lines | Persisted configuration            |

The script rejects an incorrect old password and leaves the existing credential unchanged.

### Logging and Password Safety

The log is written to:

```text
Bat Files\folder-locker.log
```

The log records folder state and authentication outcomes, but it is best to avoid confusing folder-locker logs with security guarantees. Password plaintext is accepted through the console and environment variables during hashing, but it is not written to the log.

An authorized replacement of `STORED_HASH` or `PASSWORD_HINT` modifies the `.bat` file itself. Back up the script and folder before changing credentials.

---

<a id="script-2-system-cleanup"></a>
## 2. 🧹 Full System Cleanup

**Script:** [`Bat Files/Full System Cleanup.bat`](<Bat%20Files/Full%20System%20Cleanup.bat>)

**Icon:** [`Icons/cleanup.ico`](Icons/cleanup.ico)

### Purpose

This script offers nine optional Windows, cache, and component-store cleanup steps. It measures the difference in free bytes on `C:` before and after each successful step and reports both step-level and total results.

It keeps a persistent console open and requires Administrator privileges.

### Cleanup Flow

| Input                          | Processing Stage                                       | Output                      |
| ------------------------------ | ------------------------------------------------------ | --------------------------- |
| Administrator session          | Verify elevated context                                | Continue or stop            |
| A or M approval mode           | All-at-once or per-step prompts                        | Controlled execution        |
| Nine cleanup categories        | Stop services where necessary, remove rebuildable data | Space released              |
| Before/after `C:` free space | Measure positive free-space delta                      | Step and total MB/GB report |
| Temporary state files          | Remove tracking state                                  | Final log                   |

### 🔀 Diagram

```mermaid
flowchart TD
    A[Run as Administrator] --> B{Choose approval mode}
    B -->|A| C[Approve all 9 steps]
    B -->|M| D[Prompt before each step]
    C --> E[Measure C: free space]
    D --> E
    E --> F[Run approved cleanup steps]
    F --> G[Measure free-space change]
    G --> H[Summarize and remove temporary tracking files]
    H --> I[Write cleanup log]
```

### 📦 Output Table

| Output | Location | What to expect |
|---|---|---|
| Cleanup log | Beside the `.bat` file as `Win11_Deep_Cleanup.log` | Step outcomes, warnings, and measured free-space summary |
| Cleanup changes | Windows temp/cache/update folders, Recycle Bin, and selected developer caches | Approved cleanup steps delete their targeted files |
| Temporary measurement state | `%ProgramData%\Win11DeepCleanup_<PID>\` during execution | Before/after free-space values; normally deleted at completion |
| Final space report | Console and cleanup log | Estimated positive free-space delta on `C:`; not an exact file-deletion count |

### Approval Modes

| Mode  | Behavior                                                     |
| ----- | ------------------------------------------------------------ |
| `A` | Automatically approves all nine steps with one-time approval |
| `M` | Displays details and asks Y/N before every step              |

### Nine Cleanup Steps

| Step | Area                           | Main Mechanism                                           | Safety/Effect                                  |
| ---- | ------------------------------ | -------------------------------------------------------- | ---------------------------------------------- |
| 1    | User/system TEMP               | Delete temporary entries                                 | Locked files are skipped                       |
| 2    | Windows Prefetch               | Remove `.pf` launch-cache files                        | Windows rebuilds files automatically           |
| 3    | Windows Update cache           | Stop `wuauserv`, clear download cache, restart service | Update files may be re-downloaded              |
| 4    | Delivery Optimization and logs | Clear Delivery Optimization and old Panther/Windows logs | Old logs removed according to age/target       |
| 5    | Recycle Bin                    | `Clear-RecycleBin -Force`                              | Permanently deletes recoverable files          |
| 6    | Explorer thumbnail/icon cache  | Remove `*.db` cache files                              | Thumbnails regenerate                          |
| 7    | Browser/GPU caches             | Remove cache folders for Edge, Chrome, and Brave         | Bookmarks and passwords are not targeted       |
| 8    | Developer/package caches       | Clear pip, npm, NuGet, and Gradle caches                 | Packages/sources can be restored from internet |
| 9    | Windows component store        | Run DISM StartComponentCleanup                           | Removes superseded update components           |

### Detailed Step Explanations

#### Step 1 — TEMP folders

Removes entries below `%TEMP%` and `C:\Windows\Temp`. Files that are open or locked are skipped because PowerShell deletion is run with `SilentlyContinue`.

#### Step 2 — Prefetch

Deletes Windows prefetch cache entries. It may slightly affect first-run launch timing while Windows rebuilds these optimizations.

#### Step 3 — Windows Update downloads

Stops `wuauserv`, removes `C:\Windows\SoftwareDistribution\Download`, and starts the service again. The script does not delete the update database or intentionally remove installed updates.

#### Step 4 — Delivery Optimization and logs

Stops `DoSvc`, clears Delivery Optimization files, removes old `.log` and `.etl` files from `C:\Windows\Logs`, removes installer logs from `C:\Windows\Panther`, and restarts the service.

#### Step 5 — Recycle Bin

Uses `Clear-RecycleBin -Force` across connected drives. This step is irreversible for the deleted items in the bin.

#### Step 6 — Explorer caches

Removes `.db` cache files beneath:

```text
%LOCALAPPDATA%\Microsoft\Windows\Explorer
```

#### Step 7 — Browser caches

Scans profile directories for Edge, Chrome, and Brave and removes rebuildable cache subfolders only. It does not request deletion of bookmark databases or credential storage.

#### Step 8 — Developer caches

Targets:

| Tool   | Target                            |
| ------ | --------------------------------- |
| pip    | `%LOCALAPPDATA%\pip\Cache`      |
| npm    | `%APPDATA%\npm-cache`           |
| NuGet  | `%USERPROFILE%\.nuget\packages` |
| Gradle | `%USERPROFILE%\.gradle\caches`  |

No project source folders are named in this cleanup block.

#### Step 9 — DISM component cleanup

Runs:

```bat
dism /Online /Cleanup-Image /StartComponentCleanup
```

This can take several minutes and should not be interrupted.

### Measurement and Report

Before each step, the script records `C:` free space in a private state directory under `%ProgramData%\Win11DeepCleanup_<PID>`. Afterward, it records the free-space increase and builds an equation similar to:

```text
250.00 MB (Step 1) + 1.20 GB (Step 3) + 0.00 MB (Step 2 - skipped)
```

The script then removes its temporary tracking directory and writes the final result to:

```text
Bat Files\Win11_Deep_Cleanup.log
```

> The script measures free disk space, not exact bytes removed. Temporary downloads or system processes occurring during a step can affect the result.

---

<a id="script-1-file-organizer"></a>
## 1. 📂 File Organizer by Folder

**Script:** [`Bat Files/File organizer By Folder.bat`](<Bat%20Files/File%20organizer%20By%20Folder.bat>)

**Icon:** [`Icons/File Organiser.ico`](<Icons/File%20Organiser.ico>)

### Purpose

This script runs inside the folder containing the `.bat` file and moves immediate files into developer-oriented category folders based on file extension.

It does not recursively scan subdirectories and does not rename files.

### Organization Flow

| Input                                          | Processing Stage                      | Output                          |
| ---------------------------------------------- | ------------------------------------- | ------------------------------- |
| Files in script directory                      | Match extension against category list | Category subfolders             |
| Recognized extension                           | Create category folder if missing     | File moved to category          |
| Unrecognized or unmatched extension            | Check temporary-download exclusions   | `Others\` or unchanged        |
| Duplicate category filename                    | Skip move                             | Existing file remains untouched |
| Temporary `.crdownload`, `.part`, `.tmp` | Skip                                  | File left in place              |

### 🔀 Diagram

```mermaid
flowchart TD
    A[Run in target folder] --> B[Enumerate immediate files]
    B --> C{Is this the organizer script?}
    C -->|Yes| B
    C -->|No| D{Temporary download?}
    D -->|Yes| B
    D -->|No| E{Extension recognized?}
    E -->|Yes| F[Create category if needed]
    E -->|No| G[Use Others category]
    F --> H{Same filename exists?}
    G --> H
    H -->|Yes| I[Leave original in place]
    H -->|No| J[Move file]
    I --> B
    J --> B
```

### 📦 Output Table

| Output | Location | What to expect |
|---|---|---|
| Category folders | Script directory (the script changes its working directory there) | Created only when matching files are present |
| Organized files | Matching category folder or `Others\` | Files are moved, not copied; names are preserved |
| Skipped files | Original directory | `.crdownload`, `.part`, `.tmp`, the script itself, and duplicate target names remain |
| Run status | Console | Completion message; this script does not create a dedicated log file |

### Categories

| Category          | Extensions                                                                                                                                                                                               |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Code & Scripts    | `.py`, `.js`, `.ts`, `.html`, `.css`, `.c`, `.cpp`, `.h`, `.java`, `.rs`, `.go`, `.rb`, `.php`, `.sh`, `.ps1`, `.sql`, `.md`, `.yml`, `.yaml`, `.json`, `.xml` |
| Configs & Keys    | `.env`, `.conf`, `.ini`, `.cfg`, `.properties`, `.pem`, `.key`, `.crt`, `.cer`                                                                                                         |
| Databases         | `.db`, `.sqlite`, `.sqlite3`, `.mdf`, `.bak`                                                                                                                                                   |
| VMs & Disk Images | `.iso`, `.ova`, `.vhd`, `.vhdx`                                                                                                                                                                  |
| Archives          | `.zip`, `.rar`, `.7z`, `.tar`, `.gz`                                                                                                                                                           |
| Apps & Installers | `.exe`, `.msi`, `.apk`                                                                                                                                                                             |
| Logs & Dumps      | `.log`, `.dmp`                                                                                                                                                                                       |
| Documents         | `.pdf`, `.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx`                                                                                                                                  |
| Design & Assets   | `.psd`, `.ai`, `.xd`, `.fig`, `.svg`, `.png`, `.jpg`, `.jpeg`, `.webp`                                                                                                                 |
| Media             | `.mp3`, `.wav`, `.mp4`, `.mkv`, `.avi`                                                                                                                                                         |
| Others            | Any remaining non-temporary file                                                                                                                                                                         |

### Implementation Details

The `:m` subroutine receives a folder name and extension list. The `:n` subroutine shifts through the extensions one at a time.

For each extension:

1. check for `*.<extension>` in the current directory;
2. create the category folder if it does not exist;
3. enumerate matching files; and
4. move a file only when an identical filename does not already exist in the target.

The script excludes itself by comparing `self` with `%%~nxf`, preventing accidental movement of the batch file. It also leaves active or incomplete downloads alone.

### Caveat

Files are only compared at the immediate folder level. If a file with the same name already exists in the destination, the script does not overwrite it.

---

<a id="section-quick-start"></a>
## 🚀 Quick Start

| Goal                                   | Run This                         | Recommended Privilege     |
| -------------------------------------- | -------------------------------- | ------------------------- |
| Create a Windows/driver/app backup     | `Win 11 Complete Backup.bat`   | Administrator             |
| Update Winget applications             | `Update All Programs.bat`      | Standard or Administrator |
| Lock or unlock `Private`/`Locker`  | `Lock Unlock Folder.bat`       | Standard                  |
| Clean temporary and rebuildable caches | `Full System Cleanup.bat`      | Administrator             |
| Organize developer downloads           | `File organizer By Folder.bat` | Standard                  |

The safest launch pattern is:

1. close applications that hold files open;
2. review target paths and scripts;
3. right-click and choose **Run as administrator** when required;
4. read each prompt before confirming; and
5. review the log or generated output after execution.

---

<a id="section-output-locations"></a>
## 📤 Output and Log Locations

| Script              | Primary Output                                                                              |
| ------------------- | ------------------------------------------------------------------------------------------- |
| Complete Backup     | `D:\Full Windows Backup With Apps Settings\Win11 System Backup <timestamp>` or `C:\...` |
| Update All Programs | `Bat Files\winget-update.log`                                                             |
| Lock Unlock Folder  | `Bat Files\folder-locker.log`                                                             |
| Full System Cleanup | `Bat Files\Win11_Deep_Cleanup.log`                                                        |
| File Organizer      | Category folders beside the script                                                          |

Review logs and generated backup contents before sharing or committing them. The `.gitignore` includes `Keys/` and literal `.log`/`.out` patterns; it does not necessarily ignore every file ending in `.log`. Check version-control status and inspect backup archives explicitly.

---

<a id="section-troubleshooting"></a>
## 🛠️ Troubleshooting

| Symptom                               | Likely Cause                                                        | Action                                                                    |
| ------------------------------------- | ------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| `Administrator privileges required` | Script started without elevation                                    | Restart it as Administrator                                               |
| Winget not found                      | App Installer is missing or not in `PATH`                         | Install/update App Installer from Microsoft Store                         |
| Backup falls back to `C:`           | `D:` is missing or unavailable                                    | Verify drive permissions and free space                                   |
| ZIP generation fails                  | Destination permissions or package size issue                       | Use the uncompressed backup folder and rerun from an empty/adequate drive |
| Folder is not locked                  | A file is open or names conflict                                    | Close Explorer/app handles and rerun the locker                           |
| Incorrect password                    | SHA-256 mismatch or wrong entered value                             | Use reset only if the old password is known                               |
| Cleanup service fails                 | Service is stopped or protected                                     | Restart the PC and rerun only affected steps                              |
| Recycle Bin contents disappear        | Step 5 was approved                                                 | Recovery requires third-party/previous-backup recovery tools              |
| Organizer leaves a file behind        | File has an active-download extension or duplicate destination name | Wait for download to finish or rename the destination                     |

For scripts that modify system state, run a backup and create a restore point first where practical. Review generated and log files before sharing or committing the workspace.
