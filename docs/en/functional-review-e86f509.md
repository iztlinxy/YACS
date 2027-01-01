# Desktop functional review at e86f509

[Documentation](../README.md) · [Desktop guide](yasb.md) · [Performance baseline](../benchmarks/baseline-04ffca4.md)

Reviewed on 2027-01-01 against YACS 0.4.0. All 29 desktop tests passed,
including QML lint, motion, appearance, hotkeys, settings, wallpaper, Wallhaven
and update tests. The additional [offline probe](../../tests/manual/inspect_desktop_edges.py)
uses real QML and JavaScript with simulated file storage, processes, OBS and
workspace data. Its output describes observations. A zero exit code means the
probe completed, including when a defect was reproduced.

Use the [development prerequisites](development.md) and run from the repository
root in a fresh PowerShell session. The probe accompanies this report. To compare
a later revision, keep the same inputs and compare each named field.

```powershell
$env:QT_QPA_PLATFORM = "offscreen"
python -B tests/test_desktop.py -v
python -B tests/manual/inspect_desktop_edges.py
```

## Reproduced findings

P1 affects recovery or a primary workflow. P2 covers narrower configuration
and interaction cases. No release-blocking failure was observed in these checks.

| Priority and probe | Reproduction and observed behavior | Acceptance check |
| --- | --- | --- |
| P1 · `staleUpdateAfterReload` | [YacsUpdates](../../yasb/services/updates/YacsUpdates.qml) reads a running result after reload with `startedAt = 0`. Age the last known heartbeat by 400 seconds and make the next read empty. The controller still reports applying. Its six-minute timeout checks only a freshly read record, and the missing-file timeout needs a local start time. Checks and retries stay blocked while the file is absent. | Track the last valid heartbeat across empty, malformed or unrelated reads. Recover to an explicit unknown or failed state after the grace period. A transient read must not trigger a second installation. Verify a later success and failure too. |
| P1 · `previewAfterEviction` | [Wallhaven](../../yasb/services/wallhaven/Wallhaven.qml) retains a full preview URL after its file disappears. Reopening the ID starts no job and produces no service error. The [viewer](../../yasb/modules/settings/WallhavenViewer.qml) shows Retry only for a service error, so a decoder error alone cannot request a replacement. | Evict missing or unreadable entries. Reopen or retry once, respect throttling and avoid an automatic retry loop. Check thumbnails separately. |
| P2 · `invalidStoredAlias` | A syntactically valid preferences object containing `appAliases: {a: 42}` reaches [Apps.js](../../yasb/modules/launcher/Apps.js). A search over app ID `a` throws a TypeError in `normalized`. The normal editor writes strings. | Ignore invalid values at load, preserve valid aliases and return the normal app results. Test mixed types and nulls. |
| P2 · `reservedAlias`, `duplicateAlias` | [Desktop](../../yasb/settings/Desktop.qml) accepts `media` as the alias for Weather. [Actions](../../yasb/modules/launcher/Actions.js) returns Media first. Two aliases named `zz` return Controls then Weather. The first item receives Enter. Prefix validation covers another field. | Reject or explicitly disambiguate exact collisions after case and accent normalization. Test built-in IDs, scheme keywords and user-defined aliases. |
| P2 · `unindented`, `reordered` | [WorkspaceCatalog](../../yasb/services/workspaces/WorkspaceCatalog.qml) reads all nine project workspaces. An unindented YAML sequence or a mapping with `display_name` before `name` yields no configured names, even though PyYAML reads them. Live IPC entries can still appear. | Match the parsed workspace names for all three fixtures, including dormant entries. Confirm alternative formats with GlazeWM itself before promising support. |
| P2 · `clipboardRoutes` | After changing the clipboard prefix to `clip`, the former `cb test` route is empty and `clip test` selects clipboard. [Services](../../yasb/modules/settings/ServicesPage.qml) still instructs users to type `cb`. | Bind the hint to the active prefix. Verify a letter prefix, a symbol and reset. |

## State transitions requiring live confirmation

- **Notification queue.** In `nextNoticeWithoutNewHoverEvent`, pause the first
  notice, enqueue a second and dismiss the first. [Notices](../../yasb/services/notices/Notices.qml)
  clears the pause and starts expiry. [NoticeHost](../../yasb/modules/controls/NoticeHost.qml)
  synchronizes the pause on hover and expansion changes. Keep the pointer still
  over two same-size banners and verify the second remains for more than five
  seconds, then expires after leaving. The probe verifies the service transition
  only.
- **Recording.** In `obsProcessWithoutConfirmation`, a successful process start
  without WebSocket confirmation leaves [Utilities](../../yasb/services/utilities/Utilities.qml)
  with no confirmation timer and the start button available. The status reports
  a request, not an active recording. Test slow startup, an unavailable socket
  and a repeated click. Distinguish a sent request from a confirmed recording,
  and offer a timed recovery message without assuming capture failed.

## Coverage by module

| Area | Evidence and scope | Missing implementation or next live check |
| --- | --- | --- |
| Frame, drawers and motion | Geometry, reversal and reduced motion passed in Qt. | Alternate panels ten times, close with Esc mid-transition, check focus, full screen and mixed 100–200% scales on multiple displays. |
| Dashboard, clock, calendar and weather | Calendar follows the saved locale. Weather and regional controls have simulated coverage. | Check midnight and month rollover, failed city search, stale responses and shared location across monitors. |
| Media and performance | Lyrics load on the expanded media page. Hardware polling is visibility-gated. | Verify track changes during a pending lookup, absent sensors, device disconnect and polling after closing. No online media was fetched. |
| Launcher and search providers | Ranking, pins, hidden apps and preferences passed. See alias findings. | Run keyboard-only selection for windows, calculator, units, emoji, clipboard, files and web. Confirm disabled providers remain inactive. |
| Local wallpapers and themes | Apply, carousel, palette fallback, scheme changes and typography have tests. | Change backgrounds quickly during extraction, disconnect a network library and restart with a saved scheme. Check the final palette matches the final image. |
| Wallhaven | Paging, preview and cropping have fixtures. See cache finding. | Verify rate-limit recovery and navigation while a previous preview or download finishes. No live downloads performed. |
| Settings and regional formats | All 11 section descriptors point to components. [Language & region](../../yasb/modules/settings/LanguageRegionPage.qml) exposes Windows language, units and clock format. | Seven format locales and `setRegionLocale` exist without a settings selector. Decide whether to expose them or follow Windows. Interface translation is outside the English guide's current scope. |
| Network, devices and audio | Wi-Fi join and disconnect, Bluetooth controls and audio endpoints have UI paths. | Check hidden SSIDs, failed joins, removal of the active output and Bluetooth reconnect. [Discoverable and Pairable](../../yasb/modules/settings/ConnectedDevicesPage.qml) are disabled and do not report actual state. Pairing opens Windows. Label the handoff clearly or remove misleading controls. |
| Controls, indicators and recording | OSD suppression, Keep awake, OBS and recording history are wired. | Verify brightness on unsupported displays, microphone opt-in, sleep restoration, OBS confirmation and missing recording folders. |
| Notifications | Screen selection is tested. Queue behavior was probed separately. | Check display removal and return, Do Not Disturb, history preservation, hover and full-screen behavior. |
| Sidebar, tray and session | Optional status widgets use loaders. Session commands require confirmation and clear pending state on close. | Check tray menus, keyboard layouts, Logitech refresh, absent battery, power profiles and cancel with Esc. No power command was executed. |
| GlazeWM and shortcuts | Configured key combinations and commands match the catalog. See YAML finding. | Verify IPC reconnect, dormant workspace activation and focus after moving a window between screens. |
| Desktop layer | Clock and visualizer loaders depend on their settings and window visibility. | Toggle independently, check Show Desktop, screen removal and resource release when disabled. |
| Updates and About | Release ordering and mocked host responses passed. Phase 1 verified temporary installs. | Test stale state recovery and the system probe timeout. The [guide](yasb.md) still describes Apps and Services as under development. Navigation currently includes Launcher and Services, with no separate Apps page. |

## Optimization experiments in order

1. **Remove idle test polling from the normal path.** [NoticeHost](../../yasb/modules/controls/NoticeHost.qml)
   checks for a manual test file every second while loaded, even with banners
   disabled. Make the test endpoint opt-in or event-driven. Measure file accesses
   over five minutes and preserve the manual notification workflow.
2. **Share workspace configuration reads.** Each workspace catalog starts a
   five-second timer and rereads the file. Share one parsed snapshot across
   displays and refresh on change with a fallback. Compare reads with one and
   two displays and test file replacement and recovery.
3. **Reduce search allocations.** The baseline typo query over 1,000 synthetic
   apps took 23.18 ms median and 25.69 ms P95. Cache normalized names when the
   catalog changes and build result objects after filtering. Compare the same
   six benchmark scenarios and assert identical ordering, aliases and hidden IDs.
4. **Bound preview storage.** Track temporary preview and thumbnail sizes separately
   from downloaded originals. Test eviction and recovery before introducing a quota.
   Measure bytes and cached entries after 100 unique previews. Preserve user files.
5. **Measure before shrinking fonts.** Four fonts made up 97.5% of the earlier ZIP.
   Verify glyphs, variable axes, language coverage and licensing before any subset.
   Historical variable-axis warnings predate the current UiText revision. They
   did not recur in the desktop test run and are not counted as a current defect.

The earlier five-minute CPU observation was low. None of these proposed changes
has a measured speedup yet. No live desktop restart, hardware operation, real
update, private clipboard read or settings change was needed for this review.
