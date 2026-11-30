# VI Runtime for RX 570 — Launcher (v0.1.0)

Native C# .NET 8 WPF Windows launcher for VIctory RX 570 builds (`rx580-av` experimental path and the GCN-tuned `rx570-main` profile).

## Build & Run

```powershell
dotnet build -c Release
.\bin\Release\net8.0-windows10.0.19041.0\ViRuntimeLauncher.exe
```

Optional CLI flags (for automated visual capture without launching the game):
- `--screenshot <path.png>` — renders the window and saves a PNG, then exits.
- `--dry-run` — opens with the Play dry-run command preview populated.
- `--warm-dry-run` — opens with the Prepare Shaders dry-run preview populated.

## Settings
Persisted to `%LOCALAPPDATA%\OldWolf\settings.json`.

## RX 570 profile
Play uses the main-fps lineage with GCN merge ports, CPU-side ports, and 8 GB
texture caps enabled by default. Live switches ship in `../rx570/live.txt`
(packaged as `rx570\live.txt`).

## License / Notice
Free community project. Built on VIctory (GPL-3.0) and community forks. Bring your own legally owned game copy.
