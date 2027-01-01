# Phase 3 performance measurements

[Benchmarks](README.md) · [Original baseline](baseline-04ffca4.md) · [Phase 3 samples](phase3-d40a6a2.json)

Measured on 2027-01-01 on Windows 11 build 26300 x64, Qt 6.12.1, Python
3.12.16 and YASB 3.0.0.0. Times below are milliseconds unless otherwise
specified. P95 is the nearest-rank 95th percentile. The original baseline
was `04ffca4`. The same-session comparison used `f09e44d` before and the
launcher changes in `af20518` retained by `d40a6a2` after. All samples are
local. No search terms or application names from the live catalog were recorded.

## Launcher

The launcher now builds a sorted index when apps or relevant preferences change.
It reuses normalized names, words and initials across keystrokes, groups matches
by score and copies only the selected results. The wallpaper list skips filtering
outside wallpaper mode. Search in Launcher settings also reuses normalized names.

| Synthetic catalog and query | Original median | Before median | After median | After P95 |
| --- | ---: | ---: | ---: | ---: |
| 250, empty | 1.37 | 1.37 | 0.0022 | 0.0039 |
| 250, editor | 1.61 | 1.60 | 0.19 | 0.31 |
| 250, fireofx | 5.21 | 5.39 | 1.93 | 3.02 |
| 1,000, empty | 8.00 | 8.16 | 0.0038 | 0.0044 |
| 1,000, editor | 7.57 | 7.72 | 0.56 | 0.63 |
| 1,000, fireofx | 23.18 | 22.95 | 6.36 | 8.51 |

Each case used five warm-ups and 30 measured QJSEngine calls. For 1,000 apps,
the median broad query fell 92.6% and the typo query fell 72.6% relative to the
original baseline. The empty query now returns an existing list by reference.
These timings exclude display, input, provider I/O and QML delegate creation.

**Trade-off.** A prepared index consumes memory and costs time to build.
Across 90 builds per size, the median was 2.53 ms for 250 apps and 11.28 ms
for 1,000 (P95 4.35 and 19.74). Building the larger index costs more than
the old 8.16 ms empty query. The savings apply to repeated searches. All
714 comparisons in an additional local differential check agreed on returned
rows, ranks and groups for 119 queries with fuzzy matching on and off and
limits of 1, 10 and 40. The regression suite covers ties, hidden entries,
pins, aliases and rebuilding after changes.

## Settings panel

The [settings probe](../../Scripts/benchmarks/measure_launcher_settings.py)
creates the real Launcher page offscreen with 1,000 synthetic apps and a mock
file store. Each iteration creates the page, types two filters and clears the
input. The probe checks result counts of 1,000, 999, 1 and 1,000 respectively.
It excludes compilation, native providers, rendering and frame presentation.

| Operation, 30 samples after 5 warm-ups | Before median | After median | Before P95 | After P95 |
| --- | ---: | ---: | ---: | ---: |
| Create page | 24.35 | 23.31 | 35.09 | 31.42 |
| Filter by editor | 5.77 | 0.33 | 10.23 | 1.02 |
| Narrow to fire | 2.75 | 0.81 | 4.57 | 1.25 |
| Clear filter | 9.02 | 3.30 | 11.96 | 5.08 |

## Live desktop

A full YASB reload was necessary after changing the singleton registration.
A partial hot reload had logged undefined workspace properties. After the
full reload, the log recorded one catalog load with nine names and eight bars
across two displays, without those warnings. The first bar appeared in the log
2.172 seconds after the reload message, the last at 3.206 seconds. This is one
warm reload. The original baseline had no desktop startup timing. Cold start,
end-to-end popup latency and frame pacing remain unmeasured.

| Process measurement | Original | Phase 3 |
| --- | ---: | ---: |
| Mean CPU, machine capacity | 0.0133% | 0.0189% |
| CPU P95 across five-second intervals | 0.0391% | 0.0588% |
| Median working set | 197.66 MiB | 66.66 MiB |
| Observed peak working set | 198.05 MiB | 95.29 MiB |
| Median private committed memory | 688.95 MiB | 650.09 MiB |
| Median thread count | 164 | 160 |
| Median handle count | 8,639 | 8,233 |

Both observations covered 61 readings at five-second intervals on 16 logical
processors. Mean CPU is the process CPU time delta divided by elapsed time and
16. The post-change run lasted 300.016 seconds, starting at 07:03:06 UTC.
The measurements exclude child processes. The two memory measures overlap.

**Interpretation.** The observed CPU average increased by 0.0055 percentage
points. There is no measured CPU saving in this run. Median private memory was
38.86 MiB lower (5.6%). Process ages differed. The new sample began about
16 seconds after the reload request and the working set rose from 30.72 to
95.29 MiB. The original sample used an already-running instance without
verifying its loaded revision. User activity, file cache and concurrent tests
were uncontrolled. The difference in resident memory is not evidence of a
sustained reduction. Comparing long-term memory would require equal warm-up
periods and repeated runs of the same interactions.

**Scheduled work.** These are estimates from timer intervals, not traced file
operations. With two frames sharing an engine, the workspace check runs once
per five seconds instead of twice (60 versus 120 checks over five minutes,
excluding initialization). Identical contents skip parsing. The test notice
listener now defaults to off, eliminating approximately 300 file checks in
five minutes. For diagnostics, [enable the listener](../en/development.md)
for five minutes. The dashboard clock updates on minute boundaries while its
tab is visible. The profile also suspends uptime refreshes on other tabs.

## Package and local services

| Operation | Samples | Original median | Current median | Current P95 |
| --- | ---: | ---: | ---: | ---: |
| Updater startup probe | 21 | 44.40 | 44.89 | 50.99 |
| Offline installation | 9 | 446.51 | 441.89 | 532.06 |
| Wallhaven search | 15 | 109.15 | 123.73 | 184.19 |
| Cached thumbnail | 15 | 86.37 | 91.09 | 101.16 |
| Synthetic 2 MiB transfer | 15 | 113.69 | 121.87 | 137.47 |

The first Wallhaven run was slower than the historical samples. A second
sequential comparison rebuilt both versions on the same machine. Search took
125.32 ms on `04ffca4` and 113.45 ms on `d40a6a2`, thumbnails 86.88 and
85.46 ms, and transfers 115.21 and 118.96 ms. Each used 15 samples per case.
The variation does not establish a consistent service improvement. The
launcher and idle changes did not modify those binaries' source code in phase 3.
The install P95 is the maximum of nine runs. Measurements exclude real network
transfers. See the JSON scope fields for fixture details.

A fresh clone passed all 37 desktop tests, the documentation and version checks,
the compiled service tests, package verification, preservation and recovery
checks. All 144 payload hashes matched. The ZIP contains 145 entries including
the manifest, 10,429,015 bytes compressed (+2,111 versus baseline). Build with
tests plus the path check took 9.87 seconds once. The earlier build timing
excluded the separate path check.

## Reproduction

Use the [development prerequisites](../en/development.md), a fresh checkout of
`d40a6a2` and the benchmark scripts accompanying this report. In the commands
below, `$before` points to a separate checkout of `f09e44d`. Use Windows
PowerShell for service probes and PowerShell 7 for the YASB sampler. Use a test
checkout for building because the build replaces the same-version ZIP in dist.

```powershell
python -B tests/test_desktop.py -v
python -B tests/manual/compare_launcher.py $before
python -B Scripts/benchmarks/measure_launcher.py
python -B "$before/Scripts/benchmarks/measure_launcher.py"
python -B Scripts/benchmarks/measure_launcher_settings.py --root $before
python -B Scripts/benchmarks/measure_launcher_settings.py
.\Scripts\benchmarks\Measure-Yasb.ps1 -Intervals 60
.\Scripts\build\Build-Release.ps1 -Test
python -B tests/test_package_paths.py dist/YACS-v0.4.0.zip
.\Scripts\benchmarks\Measure-UpdaterStartup.ps1 -HostPath dist/UpdaterHost.exe -Samples 21
.\Scripts\benchmarks\Measure-UpdaterInstall.ps1 -HostPath dist/UpdaterHost.exe -Package dist/YACS-v0.4.0.zip -Samples 9
.\Scripts\benchmarks\Measure-Wallhaven.ps1 -Runner dist/WallhavenClient.exe -Samples 15
```
