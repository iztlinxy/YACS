# Project organization and safe cleanup

[Documentation](../README.md) · [English guides](README.md)

Status: applied. The runtime structure remains in place. Documentation has category indexes, a common template and reproducible checks for structure, local links and reachable pages.

## Purpose

Separate desktop configuration, development tools, documentation and generated files.
The working copy may also be the active YASB installation, so a Git-ignored file is not automatically safe to delete.

## Current structure

```text
YACS/
├── .agents/skills/          Versioned project skills
├── .github/workflows/       GitHub automation
├── yasb/                    Configuration and code loaded by YASB
│   ├── config.yaml          Bar and widget registration
│   ├── components/          Reusable visual controls
│   ├── layouts/             Bar composition
│   ├── modules/             Features grouped by area
│   ├── services/            QML services and C#/PowerShell helpers
│   ├── settings/            Shared state, typography and preferences
│   ├── themes/              Theme
│   ├── widgets/             Registered entry points
│   └── fonts/               Fonts and licenses
├── glazewm/                 Window manager configuration
├── Scripts/                 Setup and update entry points
│   ├── build/               Palette and package builds
│   └── benchmarks/          Performance measurements
├── tests/                   Test runners and dependencies
│   ├── desktop/             Python interface tests
│   ├── updates/             Versions and updates
│   ├── wallpapers/          Wallpapers and Wallhaven
│   ├── fixtures/            Simulations and helpers
│   └── manual/              Visual tests
├── docs/
│   ├── README.md            Documentation index
│   ├── en/                  Current guides
│   ├── design/              Proposals and decisions with status
│   ├── benchmarks/          Reports and reproducible samples
│   ├── releases/            Version release notes
│   ├── previews/            Published screenshots
│   ├── licenses/            Credits and licenses
│   └── templates/           Documentation templates
├── README.md                Overview and quick start
├── AGENTS.md                Agent instructions
├── LICENSE
└── version.json             Distribution version
```

The names and locations of `yasb`, `glazewm` and `Scripts` are preserved because environment variables, QML imports, scripts, tests and published packages depend on them. There is no planned `src/` directory at this stage.

Modules are grouped by feature, such as `modules/controls` and `modules/settings`.
Each QML service stays with its helpers. Widgets are entry points and shared controls belong in `components/`.
Scripts retain the `Build-`, `Get-`, `Set-`, `Measure-` and `Update-` prefixes. Updater compatibility entry points and build tools needed by the package remain at the root of `Scripts/`.
The documentation runner stays at `tests/test_documentation.ps1` to preserve its path in instructions and GitHub Actions.

## Local and generated files

| Location | Policy |
| --- | --- |
| `yasb/.env` | Private configuration. Preserve it when used by the desktop and never publish it. |
| `yasb/services/updates/UpdaterHost.exe` | Generated helper required for Settings updates. |
| `yasb/services/wallhaven/WallhavenClient.exe` | Generated helper for wallpaper search and download. |
| `yasb/services/wallpapers/Read-WallpaperPalette.exe` | Generated helper for wallpaper palette extraction. |
| `yasb/yasb.log` | Active log. Let YASB manage writes and rotation. |
| `%LOCALAPPDATA%/YASB/data/IztliDots/` | User preferences, caches and state outside the repository. Exclude from project cleanup. |
| `dist/` | Regenerable build and distribution output. |
| `.venv/` | Optional, regenerable test environment. Never publish. |
| `.vscode/`, `.qmlls.ini`, `.qmllint.ini`, `__pycache__/` | Local editor configuration and regenerable caches. |

The three executables are built with `Scripts/Build-Updater.ps1`,
`Scripts/Build-Wallhaven.ps1` and `Scripts/build/Build-WallpaperPalette.ps1`.
They stay alongside their services because QML locates them through relative paths. Packaging includes them even though Git ignores them.

`.gitignore` is limited to current outputs and tools. The three helpers are excluded by exact path and packages are generated in `dist/`. Examples such as `yasb/.env.example` may be tracked. There are no generic exclusions for executables, ZIP archives, certificates or retired tools. Experiments and disposable tests use a system temporary folder outside the repository.

The [design skill](../../.agents/skills/yacs-design/SKILL.md) is kept in the project to share its instructions with the code. Its maintained reference is the [design system](../design/design-system.md). [AGENTS.md](../../AGENTS.md) defines when to use it.

## Safe cleanup procedure

From the root, inspect first.

```powershell
git fetch origin
git status --short --branch
git log --oneline origin/main..HEAD
git clean -ndx
[Environment]::GetEnvironmentVariable('YASB_CONFIG_HOME', 'User')
[Environment]::GetEnvironmentVariable('GLAZEWM_CONFIG_PATH', 'User')
```

`git clean -ndx` only lists candidates. Do not run its bulk deletion variant in an active installation, since it would also remove the private environment and helpers. Comparing with GitHub does not imply discarding unpublished local commits.

1. Identify the active installation and references to local files.
2. Select regenerable or retired items explicitly. Before deleting folders, verify their absolute paths, that they contain no tracked files and that they are not links or junctions to another location.
3. Preserve private configuration, service executables and the active log. Do not empty files open by the desktop.
4. Remove only reviewed candidates. Empty retired directories can be removed once they have no references.
5. Verify preserved runtime files are unchanged, YASB is active and relevant tests pass. Record any test that could not run and why.
6. Review `git diff --check`, update documentation and create the commit. Removing ignored files frees space but does not appear in Git.

## Documentation system

The [index](../README.md) assigns a location to each document type. Use the [template](../templates/document.md) as a starting point for a guide or proposal and adapt its sections.

- **Usage:** current instructions for installing, configuring and operating the desktop.
- **Development:** architecture, tests, builds and publishing.
- **Design:** problem, alternatives, decision, status and validation. Applied proposals link to the current usage guide.
- **Measurements:** method, environment, samples and reproducible reports.
- **Releases:** visible changes, compatibility and migration by version.

Code and current guides change in the same commit. Decisions retain their historical context with explicit status. Track tasks in GitHub Issues; experiment captures and logs stay outside published documentation.

## Checking the organization

From the repository root:

```powershell
./tests/test_documentation.ps1
git diff --check
```

The check validates runtime and documentation folders, indexes, local Markdown and HTML `href`/`src` links, and reachability of Markdown pages in `docs/`, skills and `AGENTS.md` from the index. It ignores code fences and does not check external URLs or section fragments. It does not modify the desktop or require Python. Use `-ConfigRoot 'D:\My dots'` to check another copy.
