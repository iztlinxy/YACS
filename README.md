<h1 align="center">YACS</h1>
<p align="center"><strong>Yet Another Caelestia Style</strong> · Windows 11 x64</p>
<p align="center">
  
  <a href="https://github.com/iztlinxy/YACS/releases/latest">Download</a> ·
  <a href="docs/licenses/notices.md">License</a>
</p>
<p align="center">
  <img src="docs/previews/dashboard.png" width="800" alt="YACS dashboard">
  <br><sub>Alt + B · Sample data</sub>
</p>

## Overview

YACS brings a [Caelestia](https://github.com/caelestia-dots/shell)-inspired desktop to Windows.
YASB provides the panels and app launcher. GlazeWM tiles windows across nine workspaces.
Each monitor has its own frame that hides in full screen.

### Install from the release ZIP

1. Install [YASB 3 Dev with QML](https://github.com/amnweb/yasb/releases/tag/dev) and [GlazeWM 3.10.1 or later in the 3.x series](https://github.com/glzr-io/glazewm/releases). Close both apps before changing their configuration.
2. Download the versioned **YACS ZIP** and its `.sha256` from [GitHub Releases](https://github.com/iztlinxy/YACS/releases/latest). [Verify the ZIP](docs/en/installation.md) and extract it to a permanent folder, for example `%USERPROFILE%\.config\YACS`. The folder should contain `yasb`, `glazewm`, `Scripts` and `version.json`.
3. Open PowerShell in that folder and run:

```powershell
Set-ExecutionPolicy -Scope Process RemoteSigned
.\Scripts\Set-DotfilesEnvironment.ps1 -ConfigRoot . -ErrorAction Stop
yasbc start
glazewm start
```

The script sets these environment variables for your Windows account. Use absolute paths if you set them by hand.

| Variable | Example value |
| --- | --- |
| `YASB_CONFIG_HOME` | `C:\Users\YourName\.config\YACS\yasb` |
| `GLAZEWM_CONFIG_PATH` | `C:\Users\YourName\.config\YACS\glazewm\config.yaml` |

### Update from Settings

Open **Settings → Updates → Check for updates → Update YACS files**. YACS verifies the ZIP, saves a backup beside your installation, preserves local changes and restarts the desktop applications. Update YASB and GlazeWM separately.

If you used YACS 0.3.x, extract this ZIP into a new folder once and run the setup script above. You can copy over personal files such as `yasb\.env` and reapply your changes from the old folder.

**Alt + Space** opens the launcher. Try `>settings` for preferences, **Alt + C** for controls and **Alt + 1…9** to switch workspaces.

[Installation and removal](docs/en/installation.md) · [Panels and settings](docs/en/yasb.md) · [Window shortcuts](docs/en/glazewm.md) · [Development and releases](docs/en/development.md)

[Documentation index](docs/README.md) · [Organización del proyecto y documentación](docs/es/organizacion.md)

Anyone may use, change and distribute original YACS work under the [MIT License](LICENSE).
Keep the notices when sharing copies. [Third-party credits and GPLv3 files](docs/licenses/notices.md#english).


