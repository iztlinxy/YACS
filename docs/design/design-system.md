# YACS design system

[Design](README.md) · [Panels and settings](../en/yasb.md) · [Design skill](../../.agents/skills/yacs-design/SKILL.md)

Status: applied. This reference describes the current desktop components and
conventions. Linked QML files are the source of their values. Update this guide
alongside changes to shared components.

## Identity and reference sources

YACS uses tonal surfaces, rounded shapes, Material icons and panels attached to
the desktop frame. Color, space and typography establish hierarchy. The
[settings example](../previews/ajustes.png) and [dashboard](../previews/dashboard.png)
show the composition with sample data. Screenshot colors reflect a particular
wallpaper and do not define fixed brand colors.

| Source | Responsibility |
| --- | --- |
| [Caelestia.qml](../../yasb/settings/Caelestia.qml) | Semantic light and dark palettes adapted to the wallpaper. |
| [Typography.qml](../../yasb/settings/Typography.qml) | User-selected font families and variable axes. |
| [UiText.qml](../../yasb/settings/UiText.qml) | Interface text with shared typography. |
| [MaterialIcon.qml](../../yasb/settings/MaterialIcon.qml) and [Symbols.qml](../../yasb/settings/Symbols.qml) | Icon rendering and catalog. |
| [Desktop.qml](../../yasb/settings/Desktop.qml) | Shared preferences, shortcuts and geometry. |

## Color and hierarchy

Use `Caelestia` properties so each state responds to the theme and wallpaper.
These roles describe the shared foundation. Preserve variations needed by the
component being changed.

| Role | Use |
| --- | --- |
| `frame` | Desktop frame. |
| `surface`, `lowest`, `low` | Main background and surface levels. |
| `card`, `high`, `highest` | Cards, controls and hover highlighting. |
| `text`, `muted` | Primary and secondary text. |
| `primary`, `primaryInk` | Accent and content on the accent. |
| `primaryContainer`, `secondaryContainer` | Selection and pressed states in controls such as `ActionTile`. |
| `outline`, `divider` | Borders and separators. |
| `success`, `error` | Confirmation and errors when appropriate. |

Avoid copying hex values from screenshots into views. Pair backgrounds with
content colors to preserve readability in both themes. Selection, keyboard
focus and hover are distinct states.

## Typography and icons

Use `UiText` for interface text. `Typography.sans` defaults to Google Sans Flex
with `ROND: 25`, `Typography.clock` to Rubik and `Typography.mono` to
CaskaydiaCove Nerd Font. Respect the user's chosen families.
`MaterialIcon` applies `Typography.icon` and its axes. Select glyphs through
`Symbols`.

In Settings, `SettingRow` uses 14 px for labels and 12 px for descriptions;
`ActionTile` uses 13 px for text. These are component references and can vary
for clocks, titles and metrics. Preserve wrapping or elision as appropriate and
allow long names and descriptions.

## Components and geometry

| Component | When to reuse |
| --- | --- |
| [ActionTile](../../yasb/components/ActionTile.qml) | Action buttons with selection, danger, icon and focus. Implicit height 44 px and maximum radius 20 px. |
| [TrackSlider](../../yasb/components/TrackSlider.qml) | Levels with normal or prominent variants, mute and focus states. |
| [SettingRow](../../yasb/modules/settings/SettingRow.qml) | Boolean preference with label, description and control. Minimum height 46 px, horizontal padding 12 px and radius 14 px. |
| [BarPopup](../../yasb/components/BarPopup.qml) | Popup linked to its bar's theme, visibility and geometry. |
| [SidePanel](../../yasb/components/SidePanel.qml) and [DockedSurface](../../yasb/components/DockedSurface.qml) | Side panel integrated with the frame. The surface uses a 22 px curve and overlaps the edge by 1 px. |
| [PopupHover](../../yasb/components/PopupHover.qml) | Pointer coordination between trigger and panel using `Desktop` timing. |
| [NoticeCard](../../yasb/modules/controls/NoticeCard.qml) and [NoticeHost](../../yasb/modules/controls/NoticeHost.qml) | Compact notice attached to the top-right frame with circular icon, title, age and expansion without taking focus. Uses active palette surfaces and text. |

Follow neighboring component margins, spacing and radii before creating new
ones. Measurements describe current code and may adapt to content.
The frame has an 8 px line. Bars reserve 48 px on the left, 8 px on the right
and 20 px at the top and bottom. Geometry changes require reviewing
[YASB](../../yasb/config.yaml), [FrameCorners](../../yasb/components/frame/FrameCorners.qml)
and [GlazeWM](../../glazewm/config.yaml) together.

## Interaction and composition

- Reuse controls with focus and accessible semantics. Icon-only buttons need accessible names. Check keyboard activation and visible focus.
- Preserve Escape, focus return, shortcut opening and pointer transfer to panels. Notification banners must not take user focus.
- Provide clear loading, empty and error states. Confirm operations when the service reports the result. Use brief, purposeful motion. `ActionTile` changes color in 100 ms.
- Adapt composition to available space. The [integrated Wallhaven viewer](wallhaven-ui-proposal.md) places settings beside or below the image while preserving the same operation.
- Keep visual composition in `modules`, shared controls in `components` and system queries in `services`. Add preferences to `Desktop` where appropriate, preserving private installation configuration.

## Validating visual changes

Review both themes, focus and keyboard interaction, long text, loading and error
states, and the modified panel's minimum width. Preserve the Wallhaven viewer's
320 to 1000 px coverage. Review multiple monitors when changing anchors or frame
geometry.

Run `python -B tests/test_desktop.py -v` when Python, PySide6, PyYAML and the YASB
QML modules are available. Run `./tests/test_documentation.ps1` when changing this
guide. Run tests for affected services when their behavior changes. For visual QML
inspection, use `yasbc reload` and compare the result with the requested scope.
Report what was checked and what remains pending. The [development guide](../en/development.md)
details the requirements.
