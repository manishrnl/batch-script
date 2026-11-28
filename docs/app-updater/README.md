<div align="center">

🎨 **Shortcut icon:** [View icon file](<../../Icons/App%20update.ico>)

---

### 🎯 Purpose

This script refreshes Winget sources, scans for application upgrades, lets the user temporarily skip selected package IDs, upgrades all discovered Winget packages, and removes the temporary pins afterward.

When launched without `--persistent`, the script reopens itself through `cmd /k`; closing the window therefore requires no special cleanup.

### 🔄 Update Flow

| 📥 Input                    | 🔧 Processing Stage                         | 📤 Output                                           |
| --------------------------- | ------------------------------------------- | --------------------------------------------------- |
| Winget availability         | Run `where winget`                        | Continue or stop with an error                      |
| Winget sources              | `winget source update`                    | Refreshed package metadata                          |
| Installed package set       | `winget upgrade --include-unknown`        | Upgrade scan displayed and logged                   |
| Comma-separated package IDs | Pin selected IDs temporarily                | Skip list applied                                   |
| User confirmation           | `winget upgrade --all --include-unknown`  | Upgrade command executed                            |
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

| 📦 Output            | 📍 Location                     | 📝 What to expect                                                                                                                                        |
| -------------------- | ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Upgrade log          | `Bat Files\winget-update.log` | Source refresh, scan output, upgrade messages, warnings, and exit status                                                                                 |
| Updated applications | Installed application locations | Winget-managed packages may be upgraded; installers can require network access or further prompts                                                        |
| Pin changes          | Winget pin configuration        | The script attempts to remove the IDs in the skip list after upgrading; if an ID was already pinned before the run, its existing pin may also be removed |

### 🔍 Detailed Behavior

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

### 📝 Log Location

The log is written beside the script:

```text
Bat Files\winget-update.log
```
