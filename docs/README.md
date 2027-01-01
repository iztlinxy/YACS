# YACS documentation

This index collects the project documentation. The [main README](../README.md) is the entry point for installing and using the desktop.

[English guides](en/README.md)

## Guides and reference

| Document | Contents | Update when |
| --- | --- | --- |
| [Installation and removal](en/installation.md) | Requirements, installation, updates and recovery. | Requirements, paths or installation steps change. |
| [Panels and settings](en/yasb.md) | Features, preferences and QML architecture. | Widgets, services or visible settings change. |
| [Windows and shortcuts](en/glazewm.md) | Rules, workspaces and key combinations. | GlazeWM or shared shortcuts change. |
| [Development and releases](en/development.md) | Tests, builds, measurements and publishing. | Scripts, tests or distribution change. |
| [Functional review at e86f509](en/functional-review-e86f509.md) | Reproduced edge cases, coverage gaps and performance candidates by module. | Keep this snapshot tied to its tested revision. |
| [Phase 6 follow-up](en/phase6.md) | Module changes, automated checks and remaining device tests. | Record live results separately. |
| [Project organization](en/organization.md) | Folder structure, safe cleanup and documentation conventions. | Responsibilities, folders or conventions change. |

## Measurements and distribution

| Folder | Purpose |
| --- | --- |
| [benchmarks](benchmarks/README.md) | Performance reports and raw JSON samples, including method, environment and limits. |
| [releases](releases/README.md) | Release notes named `v<version>.md` for publishing. |
| [previews](previews/README.md) | Current screenshots linked from documentation. Experiments and discarded captures are temporary. |
| [licenses](licenses/notices.md) | Credits, licenses and third-party notices. |
| [templates](templates/README.md) | Templates and instructions for new guides and proposals. |

## Maintenance rules

1. Look for an existing document and extend it if it already covers the topic.
2. Write project documentation in English. Group guides, measurements and releases by topic.
3. Update documentation in the same commit as the behavior change. Track pending work in GitHub Issues; guides describe current behavior.
4. Use relative links and descriptive lowercase names with hyphens. Include commands runnable from the root and state their requirements.
5. Record validation and limits in proposals and measurements. When applying a proposal, update its status and link the guide describing the result.
6. Link new pages from this index or their topic guide and check local paths. Keep secrets, logs and dependencies out of documentation.

Before committing, run `./tests/test_documentation.ps1` from the repository root.
The test checks structure, local destinations and pages reachable from this index.
It requires no Python and does not change YASB. See the [validation details](en/organization.md#checking-the-organization).
The [documentation workflow](../.github/workflows/documentation.yml) runs the same check on relevant pushes and pull requests.
