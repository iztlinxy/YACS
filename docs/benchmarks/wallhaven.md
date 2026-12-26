# Wallhaven C# migration measurements

[Measurements](README.md) · [Current development guide](../en/development.md)

Measured locally on 2026-12-24 on Windows 10.0.26300, AMD64, Windows PowerShell 5.1.
C# was built as an optimized x64 .NET Framework executable with the Windows compiler.
Raw samples, source SHA-256 values and environment: [wallhaven-measurements.json](wallhaven-measurements.json).

Seven fresh processes per engine and case, alternating order after one untimed
warm-up per engine. Fixture generation and compilation are outside the timer.
Every response is checked for the expected result before accepting its sample.

| Case | PowerShell median | C# median | Elapsed reduction |
| --- | ---: | ---: | ---: |
| Search, 24 local API records | 741.97 ms | 150.30 ms | 79.7% |
| Cached thumbnail, actual production CLI | 674.45 ms | 119.90 ms | 82.2% |
| Download, simulated 2 MiB file transfer | 617.89 ms | 160.75 ms | 74.0% |

| Case | PowerShell observed peak working set | C# observed peak working set | Reduction |
| --- | ---: | ---: | ---: |
| Search | 106.81 MiB | 26.10 MiB | 75.6% |
| Cached thumbnail | 97.78 MiB | 24.59 MiB | 74.9% |
| Simulated download | 85.96 MiB | 26.02 MiB | 69.7% |

| Case | PowerShell sampled peak private bytes | C# sampled peak private bytes | PowerShell CPU time | C# CPU time |
| --- | ---: | ---: | ---: | ---: |
| Search | 84.50 MiB | 19.68 MiB | 859.38 ms | 156.25 ms |
| Cached thumbnail | 80.23 MiB | 19.30 MiB | 734.38 ms | 109.38 ms |
| Simulated download | 68.17 MiB | 19.51 MiB | 750.00 ms | 156.25 ms |

Each cell is the median of that metric across the seven samples; it need not
come from the same individual sample as another cell. CPU time sums work across
process threads, so it may exceed elapsed time.

The profiler requests a 2 ms polling interval and refreshes process counters.
It records the largest observed OS peak working set and private-byte value.
Working set describes resident physical memory, including shared pages; private
bytes describe private allocations and are not equivalent to resident RAM.
Scheduling and process exit can hide the final peak, especially for private bytes.
See Microsoft's [peak working set](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64)
and [private memory](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.privatememorysize64)
definitions. These measurements cover the main helper process, not QML, curl
children or the desktop's total memory. They do not measure retained memory or leaks.

Search and download substitute the transfer boundary with local file copies in
both engines. The C# fixture links the exact production source; the PowerShell
fixture imports the unchanged historical source. No fixture/URL override is exposed
by the production executable. The download payload has a PNG signature and a
synthetic body to exercise transfer, length/header checks and file publication;
it is not a real wallpaper or an image-decoding benchmark. The cached preview is
a valid 64×64 JPEG and invokes both real production commands without network access.

Elapsed ranges were 738.64–759.02 / 137.95–161.92 ms for search,
526.80–736.47 / 111.48–131.75 ms for the cached thumbnail, and
611.29–709.56 / 145.21–172.09 ms for download (PowerShell / C#).
PowerShell's cached-preview samples showed substantial variation, which is
visible in the raw data. Results describe this machine and cache state.

The measured savings primarily remove PowerShell startup, script parsing and
pipeline/object overhead. C# uses a result list with reserved capacity, bounded
API JSON, direct file APIs and redirected curl diagnostics instead of temporary
stderr files. Existing signature/length checks, SFW filtering, HTTPS/host checks,
IPv4, transfer limits, cache behavior and no-overwrite publication are retained.
The QML thumbnail queue remains serial, and download metadata is still checked
before reusing a wallpaper. Internet latency is excluded from the comparison;
compilation does not make the Wallhaven server or network faster.

Both engines passed the same offline behavior coverage. A separate live test
returned 24 results per engine, downloaded a preview and wallpaper under 5 MiB,
and reused their cached copies without applying a desktop wallpaper. DNS was
blocked in the sandbox; the live check passed with normal network access.

The original comparison code is preserved in Git commit `0f0f30d`. Current
measurement tools run only the C# service; use the following commands from
Windows PowerShell 5.1 to measure the current implementation:

```powershell
.\Scripts\Build-Wallhaven.ps1
.\tests\wallpapers\test_wallhaven.ps1 -Live
.\Scripts\benchmarks\Measure-Wallhaven.ps1 -Samples 7
```

The ZIP ships the C# executable and source. The retired PowerShell implementation
and comparison harness are no longer in the working tree. The measurements above
remain the original recorded run; production and normal tests use the compiled engine.
