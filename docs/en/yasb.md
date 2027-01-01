[Documentation](../README.md) Â· [English guides](README.md) Â· [Installation](installation.md) Â· [Windows and shortcuts](glazewm.md) Â· [Development](development.md)

# Using the YASB desktop

## First shortcuts

**Alt + Space** opens the launcher and **Esc** closes it. Press **Alt + B**
for the dashboard, **Alt + C** for the control center, or **Alt + Z** for
Settings. **Alt + Shift + B** opens **Settings â†’ Controls â†’ Shortcuts**.

## Panels and widgets

Open **Settings â†’ Panels â†’ Motion â†’ Reduce panel motion** to skip the
dashboard, control center, launcher and YACS status panel transitions.
This also removes the animated tab indicator and wallpaper selection motion.
Hover delays and notification timeouts stay the same.

Each monitor has a frame that hides in full screen. The left and right edges
reserve 48 px and 8 px. The top and bottom edges each reserve 20 px for the
8 px line and the 12 px inner corners.

In this project's YASB 3 configuration, widget groups use `left`, `center` and
`right`. On the vertical frame these correspond to the top, middle and bottom.
Keep these keys when editing [config.yaml](../../yasb/config.yaml).

- **Left edge.** Click the nine-dot grid to open the launcher. Each workspace has a Pac-Man marker with its app icons below it. Click or scroll to switch workspaces. Hover over the vertical window title for a preview. The lower arrow opens the system tray with native menus.
- **Status.** The keyboard indicator changes with Caps Lock and opens the layout picker. The sound panel shows output, microphone and app volumes. The network panel shows Wi-Fi and Ethernet. Battery status is hidden on desktops without batteries. The microphone indicator starts disabled.
- **Logitech mouse.** Hover over or click the mouse icon in the left status group to see the detected model, battery status and connection type. Use **Refresh** to update the reading. Show or hide the widget in **Settings â†’ Panels â†’ Sidebar â†’ Logitech mouse**. It starts enabled, and your choice is saved automatically.
- **Session.** The bottom button offers lock, sleep, hibernation, sign out, restart and shutdown with confirmation. Hibernation requires Windows support.
- **Top edge.** Hover at the center or press **Alt + B**. Use the calendar arrows and click the title to return to the current month. The profile shows the Windows picture and uptime. Media controls follow the active session. Search for a city to see a seven-day forecast.
- **Performance.** Click CPU, RAM or disk rings for GPU, drives, network and battery details. CPU temperature requires a compatible LibreHardwareMonitor or OpenHardwareMonitor sensor. Closing the view stops hardware polling.
- **Right edge.** Hover or press **Alt + C** for notifications grouped by application and quick controls for Wi-Fi, Bluetooth, audio, microphone and Do Not Disturb. A hover-opened panel closes when the pointer leaves both the panel and trigger. Brightness depends on the display. Volume and brightness changes show a temporary overlay. Microphone feedback is optional. **Keep awake** keeps the system and display awake for up to one hour.
- **Recording.** **Record** uses the active OBS scene and can launch OBS to record. Enable its local WebSocket server to pause, resume or stop from the panel. **Area â†’ Snipping Tool** opens Snipping Tool for region capture. **Recordings** lists recent OBS and Snipping Tool videos. Click a file to open it.
- **Background.** Enable the clock and visualizer independently in preferences. They run behind apps. Show Desktop or animated wallpapers can obscure them.

New notifications and desktop actions appear in a banner attached to the top
right corner of the primary display by default. In **Settings â†’ Panels â†’
Notification display**, select a specific display or follow the Windows primary
display. If the selected display disconnects, banners use the primary display
until the selected display returns. Volume and brightness overlays are unchanged.
A circular icon sits beside the title and
relative time, with the message below. Expand the chevron to read more or dismiss
the banner. Hovering or expanding pauses its five-second timeout. If the next
banner appears under the pointer, its timeout waits for the pointer to leave. Clicking an
app notification opens its source; dismissing the banner preserves Windows history.

Banners cover OBS recording start, pause, resume and stop, recording errors,
Keep awake, Do Not Disturb, dark/light theme, power profiles and GlazeWM binding
modes. OBS must confirm a recording state before a recording banner appears.
If confirmation takes longer than five seconds, check OBS before retrying.
Recording may already be active when WebSocket feedback is unavailable.
Snipping Tool prompts you to select an area; it does not report an unconfirmed
recording as started. Existing notifications are not replayed at startup. Do Not
Disturb silences app banners while explicit desktop actions still give feedback.
The banner hides with the frame in full screen and never takes keyboard focus.
Disable it in **Settings â†’ Panels â†’ Level indicators â†’ Notifications and action banners**.
These YACS banners are independent of the native Windows banner settings.

## Launcher

Type to filter, use the arrow keys and press Enter to select a result. Applications
are initially listed alphabetically. Use the icon-only pin button at the right
edge of an app's row to keep it in the **Pinned** section above **All apps**.
Click the same button again to unpin it. Pins are saved across restarts.
The button also works on app search results and supports keyboard focus.
Pinning or unpinning does not launch the app. Left-click the row or press Enter
to launch; right-click does not launch apps or open a floating menu.

Open **Settings â†’ Launcher** directly or use **Panels â†’ Launcher â†’ Launcher settings**.
Choose a width and a result limit, edit prefixes, or restore their defaults.
Letter prefixes need a space before the argument. Symbol prefixes work with or
without a space. The following examples use the defaults.

| Input | Result |
| --- | --- |
| `>` | List actions. |
| `>wallpapers` or `>fondos` | Filter thumbnails and apply a wallpaper. |
| `>random` | Pick a random wallpaper. |
| `>scheme` or `>esquemas` | Filter the three schemes by name. Try `>scheme soft`. |
| `>settings` or `>personalizar` | Open preferences. |
| `>controls` | Open quick controls. |
| `>dashboard`, `>media`, `>performance`, `>weather` | Open the corresponding tab. |
| `@` | Find an open window. |
| `= 12 * 8` | Calculate an expression. |
| `~ 5 km to mi` | Convert units. |
| `: smile` | Find an emoji and select it to copy. |
| `cb` | Open clipboard history when enabled. |
| `? query` | Search Google when web search is enabled. |
| `/ report` | Search files on disk when file search is enabled. |

The action list shows nine desktop commands. The redundant shortcuts
`>windows`, `>calculator` and `>units` still work by name. Set shortcuts under
**YACS action aliases** and use them after the action prefix. Aliases must be
unique across actions, ignoring case and accents. Other commands and the
scheme selectors are reserved. The clipboard hint in Services follows your
configured prefix.

In **Applications**, filter by name to edit an alias or hide an app. Use
**Hidden only â†’ Restore** to bring it back with its existing pin. Hiding
affects the app list and app search, not open windows or files. Fuzzy search
recognizes initials and simple typos. Optional ranking uses local launch
counts for unpinned apps and equally ranked matches. **Clear counts** resets
them. Frequency ranking, clipboard history, web and file search start off.

## Personalization

**Wallpaper & Style** shows the current background. **Wallpapers** opens the
Wallhaven browser inside Settings. Search by keyword, category and sort order,
then press **Search**. Each page shows up to four wallpapers in a fixed grid
without scrolling. Use the page arrows to browse more results and click a
thumbnail for a larger preview that loads the full image. The integrated viewer
keeps **Preview** and **Scale & crop** in the same window. It offers **Fit / 100 %**,
dragging to inspect at 100 %, and arrows to move between the four wallpapers.
**Download** from Preview switches to the crop settings before confirming.
**Download** and **Download and apply** in the gallery open those settings directly.
Choose **Original** or **Fit**. The crop settings sit beside the image in wide
windows and below it in narrow windows. The discarded area is shaded; drag the
crop frame or use its arrow keys to move it. **Grid** toggles guides and **Center**
resets the position. The crop starts at your screen's pixel dimensions; choose a preset or edit
width and height. Selecting **Original** disables crop settings. **Download**
confirms the selection, and **Apply after download** can be changed before saving.
It scales proportionally and crops at the chosen position, saving a separate
PNG and preserving the original JPG or PNG in the configured Wallhaven download
folder (by default `%USERPROFILE%\Pictures\Wallhaven`).
Keep downloads outside the reserved cache directories in
`%LOCALAPPDATA%\YASB\data\IztliDots`. Wallhaven keeps up to 64 full previews
(256 MiB) in `wallhaven-previews` and 256 thumbnails (32 MiB) in
`wallhaven-thumbnails`. On successful cache access it removes the oldest
writes first and cleans abandoned transfer files older than 24 hours.
Locked files can temporarily exceed these limits.
**Download and apply** sets the chosen original or cropped image as the desktop wallpaper. Downloads appear
in the launcher's wallpaper library alongside the configured local library, and
existing complete downloads are reused. The external-link button opens the
selected wallpaper on Wallhaven.
**Back** or **Esc** in Scale & crop returns to Preview while preserving the
settings. **Esc** in Preview or the close button returns to the gallery.
Searches use public SFW results without an API key. Requests are spaced out,
and connection failures or rate limits display a retry message. Reopening a
missing preview requests the image again. **Retry preview** refreshes the
temporary copy if decoding fails and leaves saved downloads untouched. The back arrow
or **Esc** returns to the style options; leaving this view does not cancel an
active download.
YACS prepares light and dark versions of every colour scheme when it reads a
wallpaper. Previews and theme switches reuse these colours. Changing the
wallpaper refreshes the colours while keeping the selected scheme.
The reader scans every nontransparent pixel and keeps the 22 most frequent RGB groups
(4 bits per channel). Default orders their average colours by luminance for the dark
and light themes, adjusting surfaces and text for contrast. With fewer than ten
groups, the reader builds an OKLCH palette from the dominant hues instead.

Choose a preview in **Settings â†’ Wallpaper & Style â†’ Colour scheme**.
Alternatively, press **Alt + Space**, type `>scheme`, filter by name and
press Enter to apply the selected scheme.

| Scheme | Appearance |
| --- | --- |
| Default | Original wallpaper palette. |
| Contrast | Stronger text contrast and more distinct surfaces. |
| Soft | Muted wallpaper colours and gentler surface transitions. |

Gray wallpapers receive a blue accent. Unsupported presets fall back to Default.
**Follow wallpaper brightness** switches between light and dark automatically.
Changing **Dark Theme** manually turns off automatic switching.
If a wallpaper cannot be read, YACS keeps the last valid palette for the session.
Expand **Colour palettes**
below it to see both palettes with hex values and the active palette marked.
The section starts collapsed. Wallpaper colours update after Windows accepts
the new background, with a short pause for the desktop to repaint.

Below **Fonts**, **Wallpaper folders** has separate cards for the local
**Wallpaper library** and **Wallhaven downloads**, each showing its current path.
Press **Browseâ€¦** to open the system folder picker. Selecting a folder applies
and saves it immediately; cancelling leaves the current folder unchanged.
Use the reset button beside **Browseâ€¦** to restore that folder's default.
Both folders are included in the launcher library;
using the same path scans it once. Changing a folder does not move existing files
or redirect a download already in progress. Network shares can also be selected.

The library defaults to
`YASB_WALLPAPERS_PATH` when configured; downloads default to
`%USERPROFILE%/Pictures/Wallhaven`. With no additional library configured,
the launcher uses only the download folder.

For an optional `.env` fallback, keep any existing entries and add this line,
then run `yasbc reload`. A saved library path in Settings takes precedence.

```dotenv
YASB_WALLPAPERS_PATH=D:/Wallpapers
```

YASB includes subfolders. Forward and backward slashes work in Settings.
The recording panel reads local
OBS settings. `OBS_PASSWORD` overrides the WebSocket password. `OBS_EXECUTABLE`
points to `obs64.exe` for a custom installation. Keep credentials and `.env` files local.

Use the arrow keys or scroll through the launcher wallpaper carousel
to change the desktop wallpaper while the launcher stays open. YASB applies every
wallpaper choice with transitions disabled. Closing the launcher keeps the last
wallpaper you selected.

Settings opens centered at 60% of the active monitor's width and height.
The sidebar groups its pages under **Personalization** (Wallpaper & Style),
**Connectivity** (Network and Connected devices), **Controls** (Audio, Panels and Shortcuts),
**YACS** (Apps, Services and Language & region), and **System** (Updates and About).

**Shortcuts** lists the YACS and GlazeWM keyboard shortcuts inside Settings.
Filter by key combination or command, or choose an application. **Ctrl + F**
focuses the search field. Resize-mode shortcuts show the **Alt + R** prefix.
The page uses Settings' scrolling and close button; **Esc** closes Settings.

**Network** scans for Wi-Fi networks and displays the Ethernet connection.
**Connected devices** manages saved Bluetooth devices. Choose **Pair a device in
Windows** to open Windows Bluetooth settings for discovery and pairing.
**Audio** selects devices,
adjusts levels and controls mute. Use **App volumes** to refresh the application
list and mix sessions independently. **Updates** compares the local YACS version
with published YACS releases and applies file updates to copies installed from the release ZIP.
Its status card shows the installed version and a full-width **Check for updates**
button. **General** lets you choose **Stable** or **Beta** releases and show or
hide the update indicator in the sidebar. The indicator appears when a newer
version is available; click it to open Updates. Until you choose a channel,
stable installations follow stable releases and beta installations include betas.
**Customize installation** expands the installation folder, installation type
and update information. **Version History** lists the six newest releases in
the selected channel, highlights the installed version and opens a release when
clicked. **Update YACS files** appears when a package update is available.

**Panels** has expandable sections for the dashboard, launcher, sidebar, desktop
and level indicators. In **Launcher**, enable **Search bar at the top** to move
the search field above the results, or disable it to keep it at the bottom.
You can also hide result icons and descriptions. **Pinned apps** enables or
disables pinning in the launcher. Turning it off hides the pin
buttons and lists all apps alphabetically; turning it back on restores your
saved pins. The other sections control dashboard hover, the media visualiser,
sidebar widgets, the desktop clock and visualiser, and volume, brightness and
microphone feedback. Changes apply immediately and persist across restarts.

**Language & region** groups language, weather, units, and time and date settings
in rounded cards. Search for a city or region, select a result and press
**Apply location** to update the dashboard's weather location. **Clear location**
removes the saved city. Weather units switch between Celsius with km/h and
Fahrenheit with mph; CPU and GPU temperature units can be chosen independently.
Choose a 12-hour or 24-hour clock and a regional format for dates and calendar
labels (US or UK English, Spanish for Spain or Mexico, French for France,
German for Germany or Brazilian Portuguese). The YACS interface stays in English.
The system language button opens Windows language settings.

**About** shows the installed YACS version, platform and project credits,
with links to the repository, releases and upstream projects.

**Launcher** configures search providers. **Services** controls lyrics and
clipboard history. User preferences
are stored in `%LOCALAPPDATA%\YASB\data\IztliDots\preferences.json`.

All Settings pages share Wallpaper & Style's rounded cards, spacing, regular
section labels and theme-adapted text colours. Their cards follow the settings
transparency preference in both light and dark themes.

![Audio mixer with example devices](../previews/ajustes.png)

## Typography and icons

The release ZIP includes [four fonts](../../yasb/fonts/). YASB loads them
from the configuration folder without installing them globally in Windows.
Application images in the launcher, system tray and active window remain intact.

In **Settings â†’ Wallpaper & Style â†’ Fonts**, you can choose the font for each
role. Changes apply immediately and are saved for the next session.
The list includes fonts loaded by YACS and those available in Windows.
The icon selector lists the available Material Symbols families.

| Role | Default font |
| --- | --- |
| Panels, titles, buttons and text fields | Google Sans Flex with `ROND` set to 25 |
| Clocks | Rubik |
| Performance and network figures | CaskaydiaCove Nerd Font |
| Interface icons | Material Symbols Rounded |

[Typography.qml](../../yasb/settings/Typography.qml) defines families and variable
axes. Use `MaterialIcon { text: Symbols.settings }` to display a symbol.
The [catalog](../../yasb/settings/Symbols.qml) keeps Material codepoints separate
from the views. If you replace the font files, run `yasbc reload`.

## Architecture

| Folder | Responsibility |
| --- | --- |
| [settings](../../yasb/settings) | `Desktop.qml` holds defaults, signals and hotkeys. `Caelestia.qml` defines the palette. |
| [themes](../../yasb/themes) | `yasb.qml` maps colors to native widget roles. |
| [layouts](../../yasb/layouts) | `minimal.qml` places widget slots. The [frame helpers](../../yasb/components/frame) draw curves using per-monitor dimensions. |
| [widgets](../../yasb/widgets) | Entry points registered in [config.yaml](../../yasb/config.yaml). |
| [components](../../yasb/components) | `BarPopup` manages popups. `SidePanel` and `DockedSurface` anchor panels. `PopupHover` controls timing. |
| [sidebar](../../yasb/modules/sidebar) | Clock, tray, status, power profiles and session controls. |
| [dashboard](../../yasb/modules/dashboard) | Tabs, profile, calendar, weather, media and [performance](../../yasb/modules/dashboard/performance). |
| [controls](../../yasb/modules/controls) | Control center, shortcuts and level indicators. |
| [settings pages](../../yasb/modules/settings) | Settings creates pages on demand. Audio shares services with the control center. |
| [launcher](../../yasb/modules/launcher) | Search providers, actions, results and wallpaper choices. |
| [services](../../yasb/services) | Services and their scripts, grouped under `hardware`, `updates`, `utilities`, `wallpapers` and `workspaces`. |

To add a widget, create `widgets/Name/Name.qml` with `required property BarBase bar`.
Register `Name` on an edge in the YAML. Keep views in `modules`, reusable controls
in `components` and system queries in `services`. Add boolean defaults to
`Desktop.options` and read them with `Desktop.enabled("key")`. Local preferences
override defaults. Reload with `yasbc reload` after module or `qmldir` changes.
Inspect `yasbc log` for errors and run `yasbc write-qml-ini` for local editor paths.

## Windows integration

The design draws on [Caelestia Shell](https://github.com/caelestia-dots/shell) and its
[M3Palette](https://github.com/caelestia-dots/shell/blob/main/services/Colours.qml).
Windows manages authentication and locking. The right-side control center
uses [YASB notifications](https://docs.yasb.dev/preview/services/service-notifications).
Game Mode and VPN open Windows Settings. The temporary awake mode uses
[SetThreadExecutionState](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate).
YACS runs on Windows without Hyprland, Quickshell or Linux services.
