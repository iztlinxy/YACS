[YACS](../../README.md#overview) · [Installation](installation.md) · [Panels](yasb.md) · [Windows and shortcuts](glazewm.md)

# Development and releases

## Project layout

| Path | Responsibility |
| --- | --- |
| [yasb](../../yasb/) | Frame, widgets, services and preferences. See [QML architecture](yasb.md#architecture). |
| [glazewm](../../glazewm/) | Tiling, rules, shortcuts, margins and workspaces. See [GlazeWM](glazewm.md). |
| [Scripts](../../Scripts/) | Manual configuration, version lookup, ZIP packaging and file updates. |
| [tests](../../tests/) | Desktop, version and file update tests. |
| [docs](../) | English guides, previews, release notes and [licenses](../licenses/notices.md). |
| [.github/workflows](../../.github/workflows/) | GitHub Releases automation. |

## Check a working copy

Run these commands from the repository root. Desktop tests need Python,
PySide6, PyYAML and the QML modules from YASB 3. If YASB is installed
outside `C:\Program Files\YASB`, set `YASB_INSTALL_DIR` to the folder containing `core`.

```powershell
python -m pip install -r tests/requirements.txt
python -B tests/test_desktop.py -v
.\tests\test_wallpaper.ps1
.\tests\test_wallhaven.ps1
.\tests\test_version.ps1
.\Scripts\Get-DotfilesVersion.ps1
```

The suite checks frame configuration, hotkeys, the palette, launcher actions,
in-memory preferences and QML linting. Wallhaven tests use simulated network
responses to cover search, pagination, downloads, cached files and failures.
Add `-Live` to `test_wallhaven.ps1` to verify a real search, download a wallpaper
under 5 MB to a temporary directory, and check reuse of the downloaded file
and its thumbnail.
Wallhaven requests use the Windows `curl.exe` HTTPS client over IPv4 so an
unavailable IPv6 route does not stall the connection.
Thumbnail transfers use the same client and a local cache, so Qt only loads
preview images from disk.
Run `./Scripts/Build-WallpaperPalette.ps1`
to build the palette reader for your working copy. For visual testing, run
`yasbc reload` after YASB changes and press **Alt + Shift + R** to reload GlazeWM.

[version.json](../../version.json) identifies a local copy offline. Versions use
three numbers without leading zeros, such as `0.1.0`, with an optional suffix
like `-beta.1`. Reserve the `v` prefix for tags and distribution names.
Use `.\Scripts\Get-DotfilesVersion.ps1 -ConfigRoot 'D:\My dots'` to inspect another copy.

## Build and verify

On Windows with Git and PowerShell, run the following command from the repository root.

```powershell
.\Scripts\Build-Release.ps1 -Test
```

The script builds the wallpaper palette reader and packages the tracked runtime
and license files in `dist\YACS-v<version>.zip`. The ZIP includes a file inventory
for preserving local changes during later updates. The SHA-256 file goes beside
the ZIP. Add new runtime files to Git before building. The test suite applies
the package to a temporary installation and checks preservation and rollback.

## Publish a version

Update `version` in `version.json` and push the change to `main`. The
[release workflow](../../.github/workflows/release.yml) checks the version,
builds and tests the ZIP, then creates the tag and GitHub release with the ZIP
and its SHA-256 checksum. GitHub generates the release notes.

Versions ending in `-beta.N` are prereleases. The workflow skips existing
releases and drafts and stops if a tag already exists without a release.
To retry after a fix, use **Actions → Publicar YACS → Run workflow** on `main`.


