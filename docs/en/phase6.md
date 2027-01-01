# Phase 6 functional follow-up

[Documentation](../README.md) · [Original review](functional-review-e86f509.md) · [Test setup](development.md)

Revision `dbe8e23` passed 47 desktop tests using Qt offscreen. The checks
use simulated providers, processes and storage. The last column lists live
checks for phase 7. Run them on a test profile with the relevant devices.

| Module | Implementation or automated coverage | Live validation |
| --- | --- | --- |
| Frame and drawers | Existing motion tests cover clipping, reversal and reduced motion. | Switch panels mid-transition at different display scales. |
| Dashboard and weather | Settings and dashboard queue the latest city edit. Tests cover delayed lookups, search errors and Enter. | Check city changes across displays and date rollover. |
| Media and performance | Changing track cancels the pending lyrics job. Invalid lyrics entries are skipped. | Switch tracks online and unplug a sensor. |
| Launcher | Prefix routing respects disabled providers. Arrow keys skip separators across the viewport and Enter ignores headers. | Execute real results from each enabled provider. |
| Wallpapers | The palette test now checks the published accent after rapid changes. | Disconnect a network library and reopen the wallpaper picker. |
| Wallhaven | Thumbnail requests pause after a rate limit and resume on the visible page. | Navigate during a remote transfer. |
| Regional settings | All seven date formats persist. The interface language remains English. | Check native widgets after restart. |
| Network, devices and audio | Hidden SSID entry clears on adapter loss. Windows handles Bluetooth discovery and pairing. | Verify a failed join, reconnect a paired device and remove the active audio output. |
| Controls and recording | Simulated OBS reconnect sends one start request and waits for confirmation. | Check slow OBS startup, brightness and sleep restoration. |
| Notifications | Host teardown releases the hover pause. Silencing Windows banners keeps local notices. | Unplug the banner display while hovering and reconnect it. |
| Sidebar and session | Existing confirmation and cancellation paths retained. | Check tray menus, battery availability and cancellation with Esc. |
| GlazeWM | Disconnected state ignores stale IPC rows. Tests cover dormant focus and cycling without a focused workspace. | Restart IPC and move a window across displays. |
| Desktop layer | Clock and visualizer retain independent visibility controls. | Toggle both, use Show Desktop and remove the display. |
| Updates and About | Timeout recovery offers a retry. Tests cover the successful second response and updater heartbeat recovery. | Confirm displayed system details against Windows. |
