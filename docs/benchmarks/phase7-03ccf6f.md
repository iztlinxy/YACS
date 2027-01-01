# Phase 7 desktop stability and frame timing

[Baseline](baseline-04ffca4.md) · [Phase 3](phase3-d40a6a2.md) · [Phase 5](phase5-6377a54.md) · [Samples](phase7-03ccf6f.json)

Measured on 2027-01-01 with Windows 11 build 26300, 16 logical processors,
YASB 3.0.0.0, Qt 6.12.1 and Python 3.12.16. The service and search runs used a
local clone of `11afcb6`. The reloaded desktop included the workspace fix in
`ec4e8c8`. Probe changes are in `03ccf6f`.

## Live desktop

The first YASB instance predated phase 6. The first five-minute window included
other tests, shortcut input and a partial reload of both left bars near the end.
The log recorded a Windows exception (0x8001010d) before the Settings shortcut.
The same process remained responsive. Its origin is unresolved. The global
shortcut did not expose a targetable Settings window to the automation tool.

After a full CLI reload, YASB created eight bars across two displays at 100%
scale. From the reload log entry to the first and last bar entries took 3.021
and 4.463 seconds, respectively. The previous single warm reload took 2.172
and 3.206 seconds. These two observations do not establish a trend or measure
cold boot. The second sample started about 15 seconds after the reload request.

| Metric | Baseline | Existing session | Reloaded |
| --- | ---: | ---: | ---: |
| Mean CPU, machine capacity | 0.0133% | 0.0387% | 0.0202% |
| Interval CPU P95 | 0.0391% | 0.1366% | 0.0586% |
| Median working set, MiB | 197.66 | 155.79 | 54.89 |
| Peak working set, MiB | 198.05 | 217.70 | 97.93 |
| Median private committed memory, MiB | 688.95 | 672.13 | 539.88 |
| Median threads | 164 | 163 | 158 |
| Median handles | 8,639 | 8,389 | 8,048 |

Each series covers 61 readings spaced five seconds apart. CPU uses total
process CPU time divided by elapsed time and logical processor count. P95
uses nearest rank. Memory measures overlap. Different process ages, activity,
warm-up and overlapping tests limit comparisons. Child processes are excluded.
The reloaded process remained responsive through the second window. Its
log showed no further exceptions or warnings. CPU increased by 0.0069
percentage points versus baseline. Median private memory was 149.07 MiB
lower, while the working set grew from 16.19 to 97.78 MiB during warm-up.
These samples cannot establish long-term memory savings or leak freedom.

## Display and lifecycle checks

The visible Qt Quick probe used Direct3D 11 and the production EdgeDrawer
and PanelTransition with synthetic content. Each screen completed ten opens,
ten closes and ten reversals after warm-up. Directions alternated. Intervals
below are between consecutive queued frameSwapped callbacks within a transition.

| Refresh | Gaps | Median ms | P95 ms | Max ms |
| --- | ---: | ---: | ---: | ---: |
| 100 Hz | 672 | 10.00 | 10.15 | 10.68 |
| 59.94 Hz | 435 | 16.69 | 16.90 | 17.50 |

This measures delivery to Qt's main event loop. Application content, input
latency and physical scanout are outside the probe. A preliminary direct
callback hung the isolated probe. Polling also distorted timings. Only the
final queued, event-driven implementation contributed to the table.

Ten fresh runs of 25 offscreen tests passed. Twelve additional tests passed
at each simulated scale of 1.25, 1.5 and 2. The Launcher settings probe verified
destruction of the page and filter after each of 505 cycles with 1,000 apps.
The negative workspace test simulates missing IPC data during reconnect.
The system information probe matched Windows host and build locally.

## Local comparisons

| Median, ms | Baseline | Phase 7 |
| --- | ---: | ---: |
| Launcher, 1,000 apps, empty | 8.00 | 0.00205 |
| Launcher, 1,000 apps, editor | 7.57 | 0.572 |
| Launcher, 1,000 apps, fireofx | 23.18 | 6.657 |
| Updater startup | 44.40 | 44.82 |
| Offline installation | 446.51 | 338.86 |
| Wallhaven search | 109.15 | 110.21 |
| Cached thumbnail | 86.37 | 85.51 |
| Synthetic 2 MiB transfer | 113.69 | 116.07 |

Search medians improved 92.4% and 71.3% for the broad and typo cases. These
are JavaScript timings after indexing. Offline installation improved 24.1%
against baseline but was slower than phase 5 (267.80 ms). Service probes
exclude real internet traffic. Use the baseline commands and sample counts.

## Reproduction and limits

Use the [development prerequisites](../en/development.md). Run the drawer
probe in a graphical session with QT_QPA_PLATFORM unset or set to windows.
It shows a small non-interactive window on each screen. Run the sampler
once per session and keep reloads outside each sampling interval.

```powershell
.\Scripts\benchmarks\Measure-Yasb.ps1 -Intervals 60
python -B Scripts/benchmarks/measure_drawer.py --cycles 10
python -B Scripts/benchmarks/measure_launcher_settings.py --iterations 500
python -B tests/test_desktop.py -v
```

See [phase 6](../en/phase6.md) for the remaining device checks. WLAN was
stopped and neither OBS nor GlazeWM was running during initial inspection.
No live recording, pairing, monitor removal, sleep, real provider transaction
or system service change was performed. Physical mixed-DPI layouts and
end-to-end panel behavior still need confirmation.
