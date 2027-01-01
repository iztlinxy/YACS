[Documentation](../README.md) · [English guides](README.md) · [Installation](installation.md) · [Panels](yasb.md) · [Development](development.md)

# Window management with GlazeWM

[glazewm/config.yaml](../../glazewm/config.yaml) defines the layout.
YASB starts separately. Its `ignore` rule keeps the frame and panels out of the tiling layout.

| Shortcut | Action |
| --- | --- |
| Alt + arrows or H/J/K/L | Focus left, down, up or right. |
| Alt + Shift + arrows or H/J/K/L | Move the focused window. |
| Alt + 1…9 | Switch workspaces. Add Shift to send the window and follow it. |
| Alt + A / S / D | Previous, next or most recent workspace. |
| Alt + R | Resize with arrows or H/J/K/L. Enter or Esc exits resize mode. |
| Alt + F / M | Toggle full screen or minimize. |
| Alt + Shift + Space | Toggle floating mode. |
| Alt + T | Return a managed window to tiling. |
| Alt + Shift + R | Reload the configuration. |
| Alt + Shift + P | Pause or resume GlazeWM. |

**Alt + Z** opens YACS Settings. **Alt + Shift + B** opens **Settings → Controls → Shortcuts**.

## Workspaces and borders

Use quoted names such as `- name: '1'` in `workspaces`. Keep `keybindings`
in sync when adding or removing workspaces. The [workspace catalog](../../yasb/services/workspaces/WorkspaceCatalog.qml)
checks the configured list every five seconds and merges it with open workspaces.
Frames in the same QML engine share one subscription and configuration check.
The catalog only parses the file again when its contents change.
It reads block lists with or without indentation and accepts `name` after
other fields in the same entry. Keep each workspace in its own list item.

The `window_effects` section uses the small Windows corner radius. If you
enable the optional borders, their colors match the initial pink accent and
outline from [Caelestia.qml](../../yasb/settings/Caelestia.qml).

## Usable space inside the frame

1. Keep `reserve_space: true` on all four edges in [YASB](../../yasb/config.yaml). Each bar reserves its `thickness`. Top and bottom reserve 20 px each for the 8 px line and the 12 px inner curves. Left and right reserve 48 and 8 px. Windows uses its [desktop toolbar area](https://learn.microsoft.com/en-us/windows/win32/shell/application-desktop-toolbars) for normal maximization.
2. The default `gaps.outer_gap` adds 6 px above and below tiles and 16 px on each side, measured from the available work area. The 20 px `inner_gap` separates adjacent windows. See [GlazeWM's workspace calculation](https://github.com/glzr-io/glazewm/blob/v3.10.1/packages/wm/src/models/workspace.rs) and [Windows corner radii](https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/geometry#rounded-corners).
3. Run `yasbc reload` after bar changes. Press **Alt + Shift + R** for GlazeWM. Test a tiled window and a normally maximized window on each display.

**Alt + F** uses GlazeWM full screen. Set `window_behavior.state_defaults.fullscreen.maximized`
to `true` to request normal maximization where available. Apps with their own
full-screen mode and manually positioned floating windows can cross the frame.


