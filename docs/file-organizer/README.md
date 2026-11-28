<div align="center">

# 📂 File Organizer by Folder

**Sort files into extension-based folders—without scanning subfolders or overwriting duplicates.**

[📜 Open batch script](<../../Bat%20Files/File%20organizer%20By%20Folder.bat>) · [🏠 Project home](../../README.md)

</div>

🎨 **Shortcut icon:** [View icon file](<../../Icons/File%20Organiser.ico>)

---

## 🎯 Purpose

This script runs inside the folder containing the `.bat` file and moves immediate files into developer-oriented category folders based on file extension.

It does not recursively scan subdirectories and does not rename files.

## 🔄 Organization Flow

| 📥 Input                                      | 🔧 Processing Stage                   | 📤 Output                       |
| ---------------------------------------------- | ------------------------------------- | ------------------------------- |
| Files in script directory                      | Match extension against category list | Category subfolders             |
| Recognized extension                           | Create category folder if missing     | File moved to category          |
| Unrecognized or unmatched extension            | Check temporary-download exclusions   | `Others\` or unchanged        |
| Duplicate category filename                    | Skip move                             | Existing file remains untouched |
| Temporary `.crdownload`, `.part`, `.tmp` | Skip                                  | File left in place              |

## 🔀 Diagram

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

## 📦 Output Table

| 📦 Output | 📍 Location | 📝 What to expect |
|---|---|---|
| Category folders | Script directory (the script changes its working directory there) | Created only when matching files are present |
| Organized files | Matching category folder or `Others\` | Files are moved, not copied; names are preserved |
| Skipped files | Original directory | `.crdownload`, `.part`, `.tmp`, the script itself, and duplicate target names remain |
| Run status | Console | Completion message; this script does not create a dedicated log file |

## 🗂️ Categories

| 🗂️ Category       | 🧩 Extensions                                                                                                                                                                                            |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 👨‍💻 Code & Scripts    | `.py`, `.js`, `.ts`, `.html`, `.css`, `.c`, `.cpp`, `.h`, `.java`, `.rs`, `.go`, `.rb`, `.php`, `.sh`, `.ps1`, `.sql`, `.md`, `.yml`, `.yaml`, `.json`, `.xml` |
| 🗝️ Configs & Keys    | `.env`, `.conf`, `.ini`, `.cfg`, `.properties`, `.pem`, `.key`, `.crt`, `.cer` |
| 🗄️ Databases         | `.db`, `.sqlite`, `.sqlite3`, `.mdf`, `.bak` |
| 💽 VMs & Disk Images | `.iso`, `.ova`, `.vhd`, `.vhdx` |
| 🗜️ Archives          | `.zip`, `.rar`, `.7z`, `.tar`, `.gz` |
| 📦 Apps & Installers | `.exe`, `.msi`, `.apk` |
| 📋 Logs & Dumps      | `.log`, `.dmp` |
| 📄 Documents         | `.pdf`, `.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx` |
| 🎨 Design & Assets   | `.psd`, `.ai`, `.xd`, `.fig`, `.svg`, `.png`, `.jpg`, `.jpeg`, `.webp` |
| 🎵 Media             | `.mp3`, `.wav`, `.mp4`, `.mkv`, `.avi` |
| 📂 Others            | Any remaining non-temporary file |

## ⚙️ Implementation Details

The `:m` subroutine receives a folder name and extension list. The `:n` subroutine shifts through the extensions one at a time.

For each extension:

1. check for `*.<extension>` in the current directory;
2. create the category folder if it does not exist;
3. enumerate matching files; and
4. move a file only when an identical filename does not already exist in the target.

The script excludes itself by comparing `self` with `%%~nxf`, preventing accidental movement of the batch file. It also leaves active or incomplete downloads alone.

## ⚠️ Caveat

Files are only compared at the immediate folder level. If a file with the same name already exists in the destination, the script does not overwrite it.
