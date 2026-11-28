<div align="center">

# 🔐 Lock Unlock Folder

**Toggle folder visibility with password verification. Hidden is not encrypted.**

[📜 Open batch script](<../../Bat%20Files/Lock%20Unlock%20Folder.bat>) · [🏠 Project home](../../README.md)

</div>

🎨 **Shortcut icon:** [View icon file](../../Icons/Lock.ico)

---

## 🎯 Purpose

This script manages two folder names in the CMD **current working directory** at launch (not necessarily the folder containing the `.bat` file):

| State    | Folder Name | Attributes                   |
| -------- | ----------- | ---------------------------- |
| Unlocked | `Private` | Normal; visible              |
| Locked   | `Locker`  | Hidden and system attributes |

The password is stored in the script as a SHA-256 hash, not as plain text. The stored hash can be replaced by the built-in reset workflow.

> **Security limitation:** Hidden/system attributes are visibility controls, not encryption. Do not use this script as the only protection for highly sensitive data.

## 🔀 Locker State Flow

| Current State | Detected Condition    | Route                      |
| ------------- | --------------------- | -------------------------- |
| Locked        | `Locker` exists     | Password and unlock prompt |
| Unlocked      | `Private` exists    | Lock confirmation          |
| Missing       | Neither folder exists | Create `Private`         |

## 🔀 Diagram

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

## 📦 Output Table

| 📦 Output | 📍 Location | 📝 What to expect |
|---|---|---|
| Unlocked folder | Current working directory as `Private\` | User files are visible and accessible |
| Locked folder | Current working directory as `Locker\` | Same folder renamed and marked hidden/system; contents are not encrypted |
| Run log | Beside the `.bat` file as `folder-locker.log` | State transitions and authentication results; no password plaintext |
| Updated password configuration | Inside the `.bat` file | Successful reset updates `STORED_HASH` and `PASSWORD_HINT` |

## 🔒 Lock Workflow

| 📥 Input                   | ⚙️ Action                        | 📤 Output                        |
| --------------------------- | -------------------------------- | -------------------------------- |
| Existing `Private` folder | Ask Y/N                          | Continue or exit                 |
| Y                           | Rename `Private` to `Locker` | Hidden name change               |
| Hidden/system attributes    | Run `attrib +h +s Locker`      | Folder hidden                    |
| Rename or attribute failure | Log error                        | Folder left in recoverable state |

The script validates the rename result with `errorlevel`.

## 🔓 Unlock Workflow

| 📥 Input    | 🔧 Processing                                                      | 📤 Result                          |
| ------------ | ----------------------------------------------------------------- | ---------------------------------- |
| Password     | UTF-8 encode and calculate SHA-256                                | 64-character hash                  |
| Entered hash | Compare case-insensitively with `STORED_HASH`                   | Match or denial                    |
| Match        | Remove hidden/system attributes; rename `Locker` to `Private` | Folder restored                    |
| Mismatch     | Log denial                                                        | Folder remains locked              |
| `RESET`    | Start reset wizard                                                | Old password verification required |

## 🆕 Initial Setup

If neither folder exists, the script creates `Private` and gives instructions to place files inside it before running the script again.

## 🔑 Password Reset Flow

| 🔢 Step             | ✅ Requirement                          | 🛡️ Protection                      |
| ------------------- | --------------------------------------- | ---------------------------------- |
| Request reset       | Type `RESET` at unlock prompt         | Prevents casual password discovery |
| Verify old password | Hash and compare with stored hash       | Requires current credential        |
| Enter new password  | Hash with SHA-256                       | Plain text is not saved            |
| Enter new hint      | Update `PASSWORD_HINT`                | Hint stored only as reminder text  |
| Update script       | PowerShell replaces hash and hint lines | Persisted configuration            |

The script rejects an incorrect old password and leaves the existing credential unchanged.

## 📝 Logging and Password Safety

The log is written to:

```text
Bat Files\folder-locker.log
```

The log records folder state and authentication outcomes, but it is best to avoid confusing folder-locker logs with security guarantees. Password plaintext is accepted through the console and environment variables during hashing, but it is not written to the log.

An authorized replacement of `STORED_HASH` or `PASSWORD_HINT` modifies the `.bat` file itself. Back up the script and folder before changing credentials.
