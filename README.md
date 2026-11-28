<div align="center">

---

## ✨ Script library

| Tool | What it does | Run Scripts  |  Resources |
|---|---|---|---|
| 📂 **File Organizer** | Sorts files in its working folder into category folders by extension. | [▶ Run script](<Bat%20Files/File%20organizer%20By%20Folder.bat>) |  [📖 Guide](docs/file-organizer/README.md) |
| 🧹 **Full System Cleanup** | Offers nine optional cleanup steps for Windows and rebuildable caches, with space reporting. | [▶ Run script](<Bat%20Files/Full%20System%20Cleanup.bat>) | [📖 Guide](docs/system-cleanup/README.md) |
| 🔐 **Lock / Unlock Folder** | Hides or restores a folder using password verification. **This is not encryption.** | [▶ Run script](<Bat%20Files/Lock%20Unlock%20Folder.bat>) | [📖 Guide](docs/folder-locker/README.md) |
| 🔄 **Update All Programs** | Refreshes Winget sources, scans for upgrades, and lets you skip selected packages. | [▶ Run script](<Bat%20Files/Update%20All%20Programs.bat>) | [📖 Guide](docs/app-updater/README.md) |
| 💾 **Windows 11 Complete Backup** | Backs up application inventory, selected Windows and app settings, and drivers; can generate a restore package. | [▶ Run script](<Bat%20Files/Win%2011%20Complete%20Backup.bat>) | [📖 Guide](docs/windows-backup/README.md) |

## 🚀 Quick start

1. Choose a tool from the library above.
2. Read its guide and review the script's prompts.
3. Run it with Administrator privileges only when required.
4. Review the generated output and logs when it finishes.

> [!IMPORTANT]
> Cleanup can permanently remove files, and restore operations can overwrite data. Backup output may contain sensitive information, including Wi-Fi credentials and application settings—store it securely.

## 🛡️ Before you run

- Check the destination and actions before confirming prompts.
- The folder locker changes visibility attributes; it does **not** encrypt files.
- Do not commit files from `Keys/`, exported credentials, backup archives, or generated logs.

## 📁 Repository layout
<table align="center">
  <tr>
    <td align="left">
      📜 <code>Bat Files/</code> — Batch scripts and shortcuts<br />
      📚 <code>docs/</code> — Detailed guides for each script<br />
      🎨 <code>Icons/</code> — Icons for shortcut customization<br />
      🔑 <code>Keys/</code> — Environment and secret configuration files
    </td>
  </tr>
</table>
<div align="center">
