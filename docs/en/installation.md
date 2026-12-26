[Documentation](../README.md) · [English guides](README.md) · [Panels](yasb.md) · [Windows and shortcuts](glazewm.md) · [Development](development.md)

# Install YACS on Windows 11 x64

Download the versioned YACS ZIP and its matching `.sha256` from [GitHub Releases](https://github.com/iztlinxy/YACS/releases/latest). Open PowerShell in the download folder and use the ZIP name you downloaded.

```powershell
$zip = '.\YACS-v0.1.0.zip'
$expected = ((Get-Content -LiteralPath "$zip.sha256" -Raw).Trim() -split '\s+', 2)[0]
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) {
    throw 'The ZIP does not match its SHA-256 checksum.'
}
Unblock-File -LiteralPath $zip
```

Follow the [first-run steps in the README](../../README.md#install-from-the-release-zip). `Set-DotfilesEnvironment.ps1 -ConfigRoot . -WhatIf` previews the paths before saving them. If an open terminal still sees the old values, start both applications in a new Windows session. User preferences are stored in `%LOCALAPPDATA%\YASB\data\IztliDots`.

## Update or restore the files

In **Settings → Updates**, choose **Update YACS files** when a new version is available. YACS checks the ZIP, closes the desktop apps in your session, preserves edits and personal files, and backs up the old folder as `YACS-backup-<version>-<id>` next to your current folder. If the replacement fails, YACS restores the old folder. The compiled updater must be present in the extracted ZIP; if it is missing, extract the complete release again. Startup diagnostics are in `%LOCALAPPDATA%/YASB/data/IztliDots/update-launch.log`. For a Git checkout, use Git to update and rebuild the wallpaper palette reader when needed.

To restore a previous version, close both apps, move the current folder aside, and move the backup to the original folder path before starting them again. Keep both folders until you have verified the restored desktop.

## Remove YACS

Close both apps. Restore your previous `YASB_CONFIG_HOME` and `GLAZEWM_CONFIG_PATH` user environment variables, or remove those that point to this copy if they were previously unset. Save any personal files before removing the folder you extracted.
