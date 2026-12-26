# Updater measurements

[Measurements](README.md) · [Current development guide](../en/development.md)

Measured locally on 2026-12-24 on Windows 10.0.26300, AMD64 Family 25 Model 33,
using Windows PowerShell 5.1 and the optimized x64 C# .NET Framework executable.
These results describe this machine and filesystem cache state, not a universal guarantee.

| Scope | Samples per engine | PowerShell median | C# median | Median reduction |
| --- | ---: | ---: | ---: | ---: |
| New process, minimal output, exit | 9 | 247.15 ms | 64.47 ms | 74% |
| Warm offline file installation | 5 | 931.66 ms | 520.32 ms | 44% |

Startup ranges were 241.69–251.21 ms for PowerShell and 59.70–67.62 ms for C#.
The first observed starts were 266.96 ms and 70.52 ms respectively; they are not
controlled cold starts. The startup probe does not launch the actual worker or
validate an installation. It isolates interpreter/runtime startup overhead.

The install benchmark loads both implementations into a PowerShell process and
warms each once before alternating the timed runs. Each run starts with a fresh
extraction of the same 10,347,536-byte `YACS-v0.2.0.zip`, marks the baseline as
version `0.0.0` and adds a private `.env` and modified GlazeWM configuration.
Setup is outside the timer. Timed work covers package extraction, inventory and
per-file hash verification, preserving local edits, and replacing the directory
while keeping its backup. ZIP checksum download/verification, process startup,
real desktop stop/restart, backup deletion and fixture cleanup are excluded.

Installation ranges were 901.71–935.46 ms for PowerShell and 507.72–540.69 ms for C#.
In the C# median sample, verification took 429 ms, local file merge 84 ms and
directory replacement 4 ms. Filesystem and ZIP work still dominate the compiled
implementation. Compilation improves the measured overhead; it does not make
network transfers faster or eliminate disk work. Memory use was not measured.

The functional fix is separate from these speed results: a detached PowerShell
launch could fail before writing status, leaving Settings with a generic timeout.
A copied-script launch test reproduced a Windows script-signing policy rejection.
The compiled update engine no longer launches that script. Settings monitors the
short host, receives its startup acknowledgement or diagnostic, and reads atomic
worker progress updates. Windows execution and trust policies remain in place.

The original comparison code is preserved in Git commit `0f0f30d`. Current
measurement tools run only the C# host and installer; the current `Update-Yacs.ps1`
is a compatibility bridge to C#. Measure the current implementation after building it:

```powershell
.\Scripts\Build-Updater.ps1
.\Scripts\benchmarks\Measure-UpdaterStartup.ps1 -Samples 9
.\Scripts\benchmarks\Measure-UpdaterInstall.ps1 -Package .\dist\YACS-v0.2.0.zip -Samples 5
```

The exact package is identified by its SHA-256 in [install.json](updater-install.json).
Raw samples: [startup](updater-startup.json), [installation](updater-install.json).
Do not compare a rebuilt ZIP to these figures without recording its checksum.
