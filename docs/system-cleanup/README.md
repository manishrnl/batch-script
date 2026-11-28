<div align="center">

# 🧹 Full System Cleanup

**Choose targeted Windows cleanup steps and review the reported space change.**

[📜 Open batch script](<../../Bat%20Files/Full%20System%20Cleanup.bat>) · [🏠 Project home](../../README.md)

</div>

🎨 **Shortcut icon:** [View icon file](../../Icons/cleanup.ico)

---

## 🎯 Purpose

This script offers nine optional Windows, cache, and component-store cleanup steps. It measures the difference in free bytes on `C:` before and after each successful step and reports both step-level and total results.

It keeps a persistent console open and requires Administrator privileges.

## 🔄 Cleanup Flow

| 📥 Input                      | 🔧 Processing Stage                                    | 📤 Output                    |
| ------------------------------ | ------------------------------------------------------ | --------------------------- |
| Administrator session          | Verify elevated context                                | Continue or stop            |
| A or M approval mode           | All-at-once or per-step prompts                        | Controlled execution        |
| Nine cleanup categories        | Stop services where necessary, remove rebuildable data | Space released              |
| Before/after `C:` free space | Measure positive free-space delta                      | Step and total MB/GB report |
| Temporary state files          | Remove tracking state                                  | Final log                   |

## 🔀 Diagram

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

## 📦 Output Table

| 📦 Output | 📍 Location | 📝 What to expect |
|---|---|---|
| Cleanup log | Beside the `.bat` file as `Win11_Deep_Cleanup.log` | Step outcomes, warnings, and measured free-space summary |
| Cleanup changes | Windows temp/cache/update folders, Recycle Bin, and selected developer caches | Approved cleanup steps delete their targeted files |
| Temporary measurement state | `%ProgramData%\Win11DeepCleanup_<PID>\` during execution | Before/after free-space values; normally deleted at completion |
| Final space report | Console and cleanup log | Estimated positive free-space delta on `C:`; not an exact file-deletion count |

## 🎛️ Approval Modes

| 🎛️ Mode | Behavior                                                     |
| ----- | ------------------------------------------------------------ |
| `A` | Automatically approves all nine steps with one-time approval |
| `M` | Displays details and asks Y/N before every step              |

## 🧹 Nine Cleanup Steps

| 🔢 Step | 🧹 Area                        | ⚙️ Main Mechanism                                        | ⚠️ Safety/Effect                               |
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

## 🔍 Detailed Step Explanations

### 1. 🧹 TEMP folders

Removes entries below `%TEMP%` and `C:\Windows\Temp`. Files that are open or locked are skipped because PowerShell deletion is run with `SilentlyContinue`.

### 2. ⚡ Prefetch

Deletes Windows prefetch cache entries. It may slightly affect first-run launch timing while Windows rebuilds these optimizations.

### 3. 🔄 Windows Update downloads

Stops `wuauserv`, removes `C:\Windows\SoftwareDistribution\Download`, and starts the service again. The script does not delete the update database or intentionally remove installed updates.

### 4. 📦 Delivery Optimization and logs

Stops `DoSvc`, clears Delivery Optimization files, removes old `.log` and `.etl` files from `C:\Windows\Logs`, removes installer logs from `C:\Windows\Panther`, and restarts the service.

### 5. 🗑️ Recycle Bin

Uses `Clear-RecycleBin -Force` across connected drives. This step is irreversible for the deleted items in the bin.

### 6. 🖼️ Explorer caches

Removes `.db` cache files beneath:

```text
%LOCALAPPDATA%\Microsoft\Windows\Explorer
```

### 7. 🌐 Browser caches

Scans profile directories for Edge, Chrome, and Brave and removes rebuildable cache subfolders only. It does not request deletion of bookmark databases or credential storage.

### 8. 👨‍💻 Developer caches

Targets:

| Tool   | Target                            |
| ------ | --------------------------------- |
| pip    | `%LOCALAPPDATA%\pip\Cache`      |
| npm    | `%APPDATA%\npm-cache`           |
| NuGet  | `%USERPROFILE%\.nuget\packages` |
| Gradle | `%USERPROFILE%\.gradle\caches`  |

No project source folders are named in this cleanup block.

### 9. 🪟 DISM component cleanup

Runs:

```bat
dism /Online /Cleanup-Image /StartComponentCleanup
```

This can take several minutes and should not be interrupted.

## 📊 Measurement and Report

Before each step, the script records `C:` free space in a private state directory under `%ProgramData%\Win11DeepCleanup_<PID>`. Afterward, it records the free-space increase and builds an equation similar to:

```text
250.00 MB (Step 1) + 1.20 GB (Step 3) + 0.00 MB (Step 2 - skipped)
```

The script then removes its temporary tracking directory and writes the final result to:

```text
Bat Files\Win11_Deep_Cleanup.log
```

> The script measures exact bytes removed. Temporary downloads or system processes occurring during a step can affect the result.
