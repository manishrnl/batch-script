<div align="center">

# ❌ Close All Application

**Save supported open documents, close active applications, and leave protected Windows processes running.**

[📜 Open batch script](<../Bat%20Files/Close%20All%20Application.bat>) · [🏠 Project home](../README.md)

</div>

🎨 **Shortcut icon:** [View icon file](<../Icons/Close%20Button.ico>)

---

## 🎯 Purpose

This script gives Windows applications a save-and-close workflow. It discovers applications with visible windows, sends save shortcuts to applications that can hold unsaved work, requests graceful closure, and reports any application that remains open.

The script requests Administrator privileges automatically when needed. It does not force-close applications that can hold unsaved work; applications on its no-save list may be force-closed after a close request.

## ⚠️ Important

- Save shortcuts are application commands, not a guarantee that every document was saved.
- Untitled Office documents use the Save As dialog and are saved in the fallback folder.
- Unsaved apps that remain open are reported and require manual action.
- Browsers, messaging apps, media players, launchers, and other configured no-save apps are closed without sending save commands.
- Core Windows processes such as Explorer, the Windows shell, Task Manager, System Settings, and Sign-in components are never targeted.

## 🔄 Close Flow

| Stage | What happens | Result |
|---|---|---|
| Discovery | Enumerates processes with visible window titles | Builds the close list |
| Protection check | Excludes core Windows processes | Protected apps remain open |
| Save phase | Sends the save shortcut to supported apps | Existing work is asked to save |
| Save As fallback | Handles detected Save As/export dialogs | Untitled Office work is saved to the fallback folder |
| Close phase | Calls `CloseMainWindow()` for each app | Apps receive a graceful close request |
| Waiting period | Waits up to 15 seconds | Remaining save-capable apps are detected |
| No-save cleanup | Force-closes leftover configured no-save apps | Tray-only apps can finish closing |
| Report | Reports apps that remain open | User can save and close them manually |

```mermaid
flowchart TD
    A[Launch batch script] --> B{Administrator?}
    B -->|No| C[Restart elevated]
    B -->|Yes| D[Find applications with visible windows]
    D --> E{Open apps found?}
    E -->|No| F[Display no applications found]
    E -->|Yes| G{Protected Windows process?}
    G -->|Yes| D
    G -->|No| H{In no-save list?}
    H -->|Yes| I[Skip save command]
    H -->|No| J[Send save shortcut]
    J --> K{Save As dialog?}
    K -->|Yes| L[Save in fallback folder]
    K -->|No| M[Keep existing save location]
    I --> N[Request graceful close]
    L --> N
    M --> N
    N --> O{App still open?}
    O -->|No save needed| P[Close or force-close as configured]
    O -->|Save-capable| Q[Wait, then report if still open]
```

## 💾 Save Behavior

| Application type | Shortcut or handling |
|---|---|
| VS Code | `Ctrl+K`, then `S` — Save All |
| Eclipse / Visual Studio | `Ctrl+Shift+S` — Save All |
| Untitled Word, Excel, or PowerPoint documents | `F12` opens Save As |
| Other save-capable applications | `Ctrl+S` |
| Configured no-save applications | No save shortcut is sent |

## 📂 Fallback Folder

When a Save As or export dialog is detected, the script creates the folder below and saves the new file with an application name and timestamp:

```text
<Desktop>\Close Application Data\
```

For example:

```text
<Desktop>\Close Application Data\winword_20261130_200608
```

If no Save As dialog appears, the script assumes the application saved through its existing save flow or did not have new untitled content.

## 🚫 Configured No-Save Applications

The script skips save commands for browsers, mail and chat clients, media players, calculators, remote tools, and selected system or utility apps. Examples include Chrome, Edge, Firefox, Outlook, Teams, Slack, Spotify, VLC, Steam, Zoom, and AnyDesk.

Names use process names rather than window titles. Wildcards such as `Zoho*` are supported.

## ▶️ How to Run

1. Save your work if you want explicit control over every document.
2. Close or review dialogs that may already be open.
3. Run `Close All Application.bat`.
4. Approve the Administrator prompt if Windows asks.
5. Review the console for saved or remaining applications.
6. If the script reports a remaining app, save that app manually and close it.

## 🛠️ Customizing the Lists

The PowerShell portion contains two main lists:

- `$protected` — processes that must never be closed.
- `$noSave` — processes that should be closed without save commands.

Add exact process names or wildcard patterns to either list. Process names are case-insensitive and can be checked in Task Manager from the **Processes** or **Details** view.