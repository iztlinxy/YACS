[Documentation](../README.md) · [Installation](installation.md) · [Panels](yasb.md) · [Windows and shortcuts](glazewm.md)

# Development and releases

## Project layout

| Path | Responsibility |
| --- | --- |
| [yasb](../../yasb/) | Frame, widgets, services and preferences. See [QML architecture](yasb.md#architecture). |
| [glazewm](../../glazewm/) | Tiling, rules, shortcuts, margins and workspaces. See [GlazeWM](glazewm.md). |
| [Scripts](../../Scripts/) | Manual configuration, version lookup, ZIP packaging and file updates. |
| [tests](../../tests/) | Desktop, version and file update tests. |
| [docs](../README.md) | User and development guides, release notes and [licenses](../licenses/notices.md). |
| [.github/workflows](../../.github/workflows/) | GitHub Releases automation. |

Keep `yasb`, `glazewm` and `Scripts` at their current paths: the installed desktop,
relative QML imports, build scripts and update inventory depend on them.

Generated files are not all disposable. A running checkout needs its private
`yasb/.env` when configured, the three compiled service executables and its active
log. Inspect ignored files before removing them; do not run `git clean -fdx`
against the active installation. Rebuild executables only when needed using the
existing build scripts below.

## Check a working copy

Run these commands from the repository root. Desktop tests need Python,
PySide6, PyYAML and the QML modules from YASB 3. If YASB is installed
outside `C:\Program Files\YASB`, set `YASB_INSTALL_DIR` to the folder containing `core`.

```powershell
.\tests\test_documentation.ps1
python -m pip install -r tests/requirements.txt
python -B tests/test_desktop.py -v
.\tests\wallpapers\test_wallpaper.ps1
.\tests\wallpapers\test_wallhaven.ps1
.\tests\updates\test_version.ps1
.\Scripts\Get-DotfilesVersion.ps1
```

The desktop runner discovers the suites in `tests/desktop/test_desktop_*.py`.
They cover Wallhaven, wallpaper, appearance, launcher, updates
and settings. Shared Qt setup and fixtures live in `tests/desktop/desktop_support.py`.
Run an individual suite with, for example,
`python -B tests/desktop/test_desktop_launcher.py` or use
`python -B -m unittest discover -s tests/desktop -p "test_desktop_*.py" -v`.

For a manual notification check, enable event banners and click **Settings →
Panels → Level indicators → Listen for test notices**. Run the command below
within five minutes. The listener stops automatically and is never saved.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\manual\Show-TestNotification.ps1
```

Check the YACS banner. Use `-Title`, `-Body` and `-DelaySeconds` to customize
the test. Use `-WhatIf` to preview without sending. The test uses a short-lived
local request in the YASB data folder and does not send a Windows toast.

The documentation check needs only PowerShell 5.1 or later. It checks the stable
folder layout, local inline Markdown and HTML link destinations, and that every
Markdown page under `docs` is reachable from
the documentation index. It skips fenced code,
external URLs and section fragments. Run it whenever documentation or paths change.
The [documentation workflow](../../.github/workflows/documentation.yml) runs the
same check for relevant pushes and pull requests.

The suite checks frame configuration, hotkeys, the palette, launcher actions,
in-memory preferences and QML linting. Wallhaven tests use simulated network
responses to cover search, pagination, downloads, cached files and failures.
Add `-Live` to `test_wallhaven.ps1` to verify a real search, download a wallpaper
under 5 MB to a temporary directory, and check reuse of the downloaded file
and its thumbnail.
Wallhaven requests use the Windows `curl.exe` HTTPS client over IPv4 so an
unavailable IPv6 route does not stall the connection.
Thumbnail transfers use the same client and a local cache, so Qt only loads
preview images from disk. QML invokes the compiled `WallhavenClient.exe` for
searches, previews and downloads; it does not launch PowerShell for Wallhaven.
Run `./Scripts/Build-Wallhaven.ps1` after changing its C# source.
Run `./Scripts/build/Build-WallpaperPalette.ps1`
to build the palette reader for your working copy. `./Scripts/Build-Updater.ps1`
builds the C# update host with the Windows .NET Framework compiler.
For visual testing, run
`yasbc reload` after YASB changes and press **Alt + Shift + R** to reload GlazeWM.

[version.json](../../version.json) identifies a local copy offline. Versions use
three numbers without leading zeros, such as `0.1.0`, with an optional suffix
like `-beta.1`. Reserve the `v` prefix for tags and distribution names.
Use `.\Scripts\Get-DotfilesVersion.ps1 -ConfigRoot 'D:\My dots'` to inspect another copy.

## Build and verify

On Windows with Git and PowerShell, run the following command from the repository root.

```powershell
.\Scripts\build\Build-Release.ps1 -Test
```

The script builds the wallpaper palette reader, update host and Wallhaven client, then packages the tracked runtime
and license files in `dist\YACS-v<version>.zip`. The ZIP includes a file inventory
for preserving local changes during later updates. The SHA-256 file goes beside
the ZIP. Add new runtime files to Git before building. The test suite applies
the package to temporary installations with the compiled engine. It checks
validation, preservation and failures before
replacement. The host test checks detached startup, error reporting and path validation
without downloading files or stopping the desktop.
When packaging from PowerShell 7, the installer transaction test runs in Windows
PowerShell so it loads the same .NET Framework runtime as the updater executable.
Wallhaven tests exercise the compiled client with simulated responses. `-Live`
also checks the real search/download/cache flow without applying a wallpaper.

After building, run the following additional check with Python and PyYAML.
It compares the source tree against the ZIP and resolves literal local imports,
QML registrations, service paths, layouts and widgets. It cannot check dynamic
paths or load native plugins.

```powershell
$version = (.\Scripts\Get-DotfilesVersion.ps1).Version
python -B tests/test_package_paths.py "dist/YACS-v$version.zip"
```

## Maintain the icon font

Add Material Symbols codepoints to [Symbols.qml](../../yasb/settings/Symbols.qml).
Regenerate the variable font from a checkout containing the original font at
`5aad045`. Commit the catalog and generated font together. Normal builds use
the checked-in font.

```powershell
python -m pip install fonttools==4.60.1
python Scripts/build/subset_icons.py
python -B tests/desktop/test_desktop_appearance.py AppearanceTests.test_typography
```

## Measure the desktop

Run the sampler with one active YASB instance. The drawer probe displays
a temporary window on each monitor and needs a graphical session. The launcher
probes use synthetic apps and local storage. Keep measurement output in `dist/`
or outside the checkout.

```powershell
.\Scripts\benchmarks\Measure-Yasb.ps1 -Intervals 60
python -B Scripts/benchmarks/measure_drawer.py --cycles 10
python -B Scripts/benchmarks/measure_launcher.py
python -B Scripts/benchmarks/measure_launcher_settings.py --iterations 500
```

## Measure Wallhaven

Use Windows PowerShell 5.1 for the benchmark; its profiler loads the .NET Framework test assembly.

```powershell
.\Scripts\Build-Wallhaven.ps1
.\tests\wallpapers\test_wallhaven.ps1 -Live
.\Scripts\benchmarks\Measure-Wallhaven.ps1 -Samples 7
```

The benchmark measures the current C# service in new processes with local inputs and validates
every response. It records elapsed time, process CPU time, observed peak working
set and sampled peak private bytes. The cached-preview case invokes the actual
production executables; search and download use test-only transport injection
to exclude Internet latency. No injection option is exposed in the production CLI.

## Diagnose and measure the updater

Settings runs `yasb/services/updates/UpdaterHost.exe` as a monitored short process.
The host acknowledges startup and launches a copy of itself outside the installation,
so replacing the installation does not lock the running executable. The worker
downloads over HTTPS using Windows curl, checks the ZIP checksum and inventory,
preserves local files and keeps the previous folder as a backup. The production
update engine does not invoke a PowerShell script. `Scripts/Update-Yacs.ps1`
is a small compatibility entry point that delegates to the compiled host.
Its path must remain in the ZIP inventory so older released updaters accept
the new package; it contains no separate installation engine.

The worker writes progress to `%LOCALAPPDATA%/YASB/data/IztliDots/update-result.json`
and diagnostics to `update-launch.log` in that directory. The log includes process
startup and download, verification, desktop stop, file merge and replacement timings.
Settings displays launch errors immediately. A worker heartbeat updates progress
timestamps during long operations.

```powershell
.\Scripts\Build-Updater.ps1
.\tests\updates\test_updater_host.ps1
.\Scripts\benchmarks\Measure-UpdaterStartup.ps1
$version = (.\Scripts\Get-DotfilesVersion.ps1).Version
.\Scripts\benchmarks\Measure-UpdaterInstall.ps1 -Package ".\dist\YACS-v$version.zip"
```

`tests/updates/test_updater_live.ps1 -SeedPackage <ZIP> -Tag <published-tag> -HostPath <UpdaterHost.exe>`
checks the real HTTPS download, ZIP checksum, file inventory and progress result
in a temporary installation. It passes `--verify-download` and leaves the desktop
and installation in place. `-Install` also applies the downloaded package in the
fixture, and requires YASB and GlazeWM to be stopped first.

The startup probe measures a new process and one line of output. The install
benchmark uses temporary copies of the ZIP with local edits and measures
the current compiled engine after a warm-up.
It does not stop the real desktop. Neither
benchmark measures download or desktop restart latency.

## Publish a version

Update `version` in `version.json` and push the change to `main`. The
[release workflow](../../.github/workflows/release.yml) checks the version,
builds and tests the ZIP, then creates the tag and GitHub release with the ZIP
and its SHA-256 checksum. Notes come from `docs/releases/<tag>.md` when present;
otherwise GitHub generates them.

Versions ending in `-beta.N` are prereleases. The workflow skips existing
releases and drafts and stops if a tag already exists without a release.
To retry after a fix, use **Actions → Publicar YACS → Run workflow** on `main`.
