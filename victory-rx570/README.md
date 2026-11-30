# VIctory RX 570 (Old Wolf)

**Old GPUs still hunt.** A fork of [VIctory](https://github.com/Marvisak/VIctory)
that runs the Xbox Series build of Grand Theft Auto VI on GPUs **without mesh
shaders**. This tree is tuned for an AMD **Radeon RX 570 8 GB** (Polaris / GCN),
based on [victory-rx580-better](https://github.com/Meltan255/victory-rx580-better)
(Old Wolf).

> **Status, 2026-11-30: experimental, not playable yet.** The game boots, loads
> the world and draws the full city on Polaris-class GPUs, at about **2 fps** in
> busy streets before the RX 570 profile switches. Crashes and visual bugs are
> still common. Bring your own legally obtained game files; nothing from the game
> is in this repository or its releases.

![Old Wolf launcher](docs/img/oldwolf.png)

## Quick start (release package)

1. Install the [.NET 8 Desktop Runtime](https://dotnet.microsoft.com/download/dotnet/8.0) (x64).
2. Download the release zip and unpack it anywhere.
3. Run `OldWolf.exe`, press **Change** and pick the folder that holds
   `game_scarlett_master.exe`.
4. First time only: press **Prepare**. It translates the game's shaders for
   your GPU. It takes a long time (tens of minutes) and is needed only once.
5. Press **Play**.

Do not run the launcher as administrator. It watches your RAM and closes the
game before the PC runs out of memory.

### Requirements

- Windows 10 or 11, x64, Direct3D 12 GPU (mesh shaders **not** needed)
- CPU with AVX2
- 8 GB VRAM and about 20-24 GB of free RAM (page file on) for the city
- Target: **RX 570 8 GB** (also runs the RX 580 profile path)

## What this fork adds on top of Old Wolf

Everything in the upstream RX 580 README (mesh fallback, `ei_merge`/`ei_flat`,
GCN fixes, lighting stand-in, Old Wolf launcher), **plus an RX 570 launch
profile** that turns on the high-impact switches which ship off by default:

| Area | Switches | Expected effect |
|------|----------|-----------------|
| Mesh-fallback merging | `ei_merge=2`, `ei_flat=1`, `ei_flat_sort=1`, `mesh_batch=8` | City GPU ~340→200 ms (measured on RX 580; same code path on RX 570) |
| CPU submit path | `port_guard`, `port_journal`, `copy_fast`, `find_fix`, `work_pool`, … | README: CPU is the main limit, not the GPU |
| 8 GB VRAM | `tex_cap=512`, `vram_gate=1024`, `mip_drop=3` | Fewer textures resident under pressure |
| Live tuning | `rx570/live.txt` | Edit while running; Ctrl+Alt+1..9 cycles overlay slots |

See [rx570/README.md](rx570/README.md) for the full switch list and what to
leave off (`VICTORY_PORT_CONSTANTS` halves outdoor fps on AMD).

### Measured baseline (RX 580 8 GB, pre-profile)

Diagnostic build, Series S profile, 720p window, FSR ultra performance, no
frame generation. RX 570 is ~10–15 % slower (32 CUs vs 36).

| Scene | Draws per frame | Frame time | FPS |
|-------|----------------:|-----------:|----:|
| Looking at the ground, city | ~1,650 | ~250 ms | ~4 |
| Lucia / Jason street | ~6,000 | ~470-560 ms | ~2 |

The CPU side (preparing and submitting each frame) is the main limit, not
the GPU.

## What this fork adds

- **Mesh shaders without mesh shader hardware.** Each mesh program runs as a
  compute shader that writes its vertices, indices and per-primitive data to a
  scratch buffer; a pass of ours clamps the title's indirect arguments on the
  GPU and turns them into `ExecuteIndirect` dispatches and draws. Based on the
  VIctory mesh fallback (issue #3, PR #961).
- **Fewer GPU commands.** On GCN about 93 % of the mesh fallback time was a
  fixed cost per indirect record, not shader work. `ei_merge` and `ei_flat`
  join records into one dispatch and one draw per pipeline run (city GPU time
  ~340 ms -> ~200 ms).
- **GCN fixes:** wave32 operations split into two halves on wave64 hardware,
  no `SV_Barycentrics` path, a skip list for pipelines the AMD compiler crashes
  on, compiler-crash tolerance.
- **Lighting stand-in** for the ray-traced GI the card cannot run.
- **Texture fixes:** re-bound textures are stamped as fresh, on-screen textures
  are not evicted near the VRAM limit (wrong-colour flicker).
- **CPU work:** sharded page guards, multi-flight submit, list and allocator
  pools.
- **RX 570 profile** (this fork): GCN merge ports + CPU ports + 8 GB texture
  caps on by default in the launcher and in `rx570/live.txt`.
- **In-game switch box** (top right): fps, frame time, draws, RAM/VRAM.
  `Ctrl+Alt+1..9` toggles switches, `Ctrl+Alt+0` hides the box. All switches
  live in `rx570/live.txt` and apply about one second after you save the file.
- **Old Wolf launcher** (`launcher/`): game folder picker, shader preparation,
  Play, RAM watchdog.

## Known issues

- Pink or purple vegetation in some scenes; Lucia scenes are sometimes
  desaturated.
- Occasional title crash (`0xC0000005`) while walking or loading.
- Entering a new area can stall for several seconds while it streams in.
- AMD keeps about 4 GB of compiled shaders per app. If that cache fills up,
  the next start recompiles for a long time (black screen).
- Ray tracing, RT shadows and RT GI are not drawn.

## Building from source

Rust (see `rust-toolchain.toml`), MSVC build tools, a Windows SDK and the
.NET 8 SDK.

```powershell
# runtime, the profile all numbers above come from
cargo build --profile diag -p victory --features diagnostics

# launcher + release folder (paths are parameters of package.ps1)
cd launcher
.\package.ps1 -VictoryExe ..\target\diag\victory.exe -Zip
```

`package.ps1` also needs the Agility SDK (`D3D12Core.dll`) and the FidelityFX
FSR DLLs; see its parameters. Packaged support files ship under `rx570\`.

## Branches / provenance

- Based on `Meltan255/victory-rx580-better` @ `rx580-main-fps`
  (upstream: https://github.com/Meltan255/victory-rx580-better).
- This tree: RX 570 launch profile + docs (see git log).

## Credits

VIctory by Marvisak and its contributors. Ideas and code from community
forks: avatarmanz, Belobug, fxceless, RAZDA4A-XEN, VIctory-LITE, the write
watch PR #3615, Meltan255/victory-rx580-better, and the RX 580/570 testers
on the Old Wolf Discord. Developed with help from Claude and Gemini.

The upstream README is in [docs/upstream-README.md](docs/upstream-README.md).

## License

GPL-3.0-or-later, like VIctory. See [LICENSE](LICENSE).
