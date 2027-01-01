# Desktop and package baseline

[Measurements](README.md) · [Raw samples](baseline-04ffca4.json)

Measured on 2027-01-01 UTC using Windows 11 build 26300 x64, Python 3.12.16,
Qt 6.12.1 and Windows PowerShell 5.1 for the compiled services. The build used
revision `04ffca4` (YACS 0.4.0) in a fresh local clone. The launcher used the
same revision in the working tree. Times are in milliseconds. P95 uses nearest
rank, so for fewer than 20 samples it equals the maximum.

## Package integrity

The clean build and package tests took 11.16 seconds in one run. Documentation,
version checks and 29 offscreen desktop tests passed. The ZIP contains 145 entries
including the inventory. All 144 payload hashes matched. The path check resolved
137 imports, 16 qmldir declarations, 13 literal URLs, four layout references and
six widgets. Simulated omissions of EdgeDrawer.qml, ColourSchemes.js and
UpdaterHost.exe each failed the check as expected.

The ZIP occupies 10,426,904 bytes (23,265,690 expanded). Four compressed fonts
account for 10,166,180 bytes, including 6,641,474 for Material Symbols Rounded.
Check glyph coverage, variable axes and license terms before considering subsets.

## Timed operations

| Operation | Samples | Median | P95 |
| --- | ---: | ---: | ---: |
| Launcher, 250 apps, empty query | 30 | 1.37 | 1.53 |
| Launcher, 250 apps, editor | 30 | 1.61 | 1.81 |
| Launcher, 250 apps, fireofx | 30 | 5.21 | 5.62 |
| Launcher, 1,000 apps, empty query | 30 | 8.00 | 9.09 |
| Launcher, 1,000 apps, editor | 30 | 7.57 | 7.82 |
| Launcher, 1,000 apps, fireofx | 30 | 23.18 | 25.69 |
| Update host startup probe | 21 | 44.40 | 52.72 |
| Offline update in a temporary installation | 9 | 446.51 | 461.41 |
| Wallhaven local search | 15 | 109.15 | 135.02 |
| Wallhaven cached thumbnail | 15 | 86.37 | 92.72 |
| Wallhaven synthetic 2 MiB transfer | 15 | 113.69 | 150.67 |

The launcher times cover Apps.js in QJSEngine after five warm-ups per case.
The synthetic catalog has repeated names with distinct numeric suffixes and one
Firefox entry. Provider calls and rendering are excluded. The other probes
exclude their first run. Wallhaven includes process startup and excludes network
traffic. The offline install excludes process startup and desktop restart.
Verification accounted for a median 393 ms. Preserve all integrity checks when
profiling that phase.

## Running desktop

YASB 3.0.0.0 was already running. Sampling began at 06:34:03 UTC and covered
300.008 seconds with 61 readings at five-second intervals. Mean CPU was 0.0133%
of machine capacity (change in process CPU time divided by elapsed time and
16 logical processors). P95 across the 60 intervals was 0.0391%. Median working
set was 197.66 MiB, with a 198.05 MiB observed peak. Median private committed
memory was 688.95 MiB. These measures overlap and should not be added.

The sampler observed the existing process while other tests ran. No reload
confirmed which revision was resident. User activity was uncontrolled and child
processes were excluded. This short observation cannot establish long-term
memory stability. Cold and warm desktop startup, end-to-end panel latency,
frame timing and multi-monitor behavior remain unmeasured.

## Reproduction

Use the [development prerequisites](../en/development.md) and a clean clone.
Run the service measurements in Windows PowerShell. Run the YASB sampler with
one active instance in PowerShell 7.

```powershell
.\Scripts\build\Build-Release.ps1 -Test
python -B tests/test_package_paths.py dist/YACS-v0.4.0.zip
.\Scripts\benchmarks\Measure-UpdaterStartup.ps1 -HostPath dist/UpdaterHost.exe -Samples 21
.\Scripts\benchmarks\Measure-UpdaterInstall.ps1 -HostPath dist/UpdaterHost.exe -Package dist/YACS-v0.4.0.zip -Samples 9
.\Scripts\benchmarks\Measure-Wallhaven.ps1 -Runner dist/WallhavenClient.exe -Samples 15
python -B Scripts/benchmarks/measure_launcher.py
.\Scripts\benchmarks\Measure-Yasb.ps1
```
