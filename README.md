# YACS

**Yet Another Caelestia Style** is a [Caelestia](https://github.com/caelestia-dots/shell)-inspired desktop for Windows 11 x64. YASB provides the panels and launcher. GlazeWM tiles windows across nine workspaces.

[Download the latest release](https://github.com/iztlinxy/YACS/releases/latest) · [Installation](docs/en/installation.md) · [Documentation](docs/README.md) · [Release notes](docs/releases/README.md)

## Desktop tour

<!-- Replace the following line with the GitHub-hosted demo video URL on its own line. -->
*Demo video coming soon.*

Each monitor has its own frame that hides in full screen. Open the dashboard for media, weather and system activity. Use the launcher to switch windows, run calculations or change wallpapers. Choose a fixed color scheme or let YACS build one from your wallpaper.

## Install from the release ZIP

1. Install [YASB 3 Dev with QML](https://github.com/amnweb/yasb/releases/tag/dev) and [GlazeWM 3.x](https://github.com/glzr-io/glazewm/releases) (3.10.1 or later). Close both before setup.
2. Download the versioned **YACS ZIP** and its matching `.sha256` from [Releases](https://github.com/iztlinxy/YACS/releases/latest). [Verify the checksum](docs/en/installation.md#verify-the-download) and extract the ZIP to a permanent folder.
3. Open PowerShell in the folder containing `version.json` and run the following commands.

```powershell
Set-ExecutionPolicy -Scope Process RemoteSigned
.\Scripts\Set-DotfilesEnvironment.ps1 -ConfigRoot . -ErrorAction Stop
yasbc start
glazewm start
```

The setup script points your Windows account to the new configuration. See [installation and recovery](docs/en/installation.md) for existing setups, backups and removal.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| **Alt + Space** | Open the launcher |
| **Alt + B** | Open the dashboard |
| **Alt + C** | Open the control center |
| **Alt + Z** | Open Settings |
| **Alt + Shift + B** | Browse shortcuts |
| **Alt + 1–9** | Switch workspaces |
| **Esc** | Close the active panel |

[Panels and personalization](docs/en/yasb.md) · [Window management](docs/en/glazewm.md)

## Updates

Open **Settings → Updates → Check for updates**. Choose **Update YACS files** to verify the package, back up your installation and apply the update. Update YASB and GlazeWM separately.

## Development and licensing

See the [development guide](docs/en/development.md) to build, test and package YACS. Original YACS work is available under the [MIT License](LICENSE). Bundled fonts and adapted components have [separate licenses and credits](docs/licenses/notices.md).
