# RX 570 profile

Optimized defaults for **AMD Radeon RX 570 8 GB** (Polaris 20 / GCN 4).
Same lineage as `victory-rx580-better` (Old Wolf), retuned for the slightly
slower die (32 CUs vs 36) and 8 GB VRAM.

## What this profile turns on (vs stock main-fps)

| Switch | Why |
|--------|-----|
| `ei_merge=2`, `ei_flat=1`, `ei_flat_sort=1` | Join mesh-fallback indirect records — city GPU ~340→200 ms on RX 580; RX 570 benefits the same |
| `port_guard`, `port_journal` | ~3–5 ms/frame CPU off the submit path |
| `copy_fast` | Dirty-page copy diffs + budgeted new-area uploads |
| `find_fix`, `prep_cache_keep`, `list_views`, `sync_needed` | Hot O(N) lookups → O(log N) / cached |
| `work_pool=1` | Persistent worker pool for flush/copy-back |
| `tex_cap=512` + pressure | Cap streamed world textures under 8 GB |
| `vram_gate=1024` | Keep 1 GiB free below the adapter budget |
| `texture_mip_drop=3` | One more top mip dropped vs RX 580's `2` |

## Do **not** enable

- **`VICTORY_PORT_CONSTANTS=1`** — halves outdoor fps on AMD (issue #180).
- Frame generation — needs spare VRAM you don't have.
- Series X profile — stick to **Series S** (already the launcher default).

## Files

- `live.txt` — live switch file the launcher points at (`VICTORY_LIVE_FILE`).
  Edit while the game runs; changes apply in ~1 s.
- Launcher env defaults live in `launcher/Services/LaunchPlanBuilder.cs`
  (the `else` branch of `BuildPlayPlan`).

## Expected starting point

Same diagnostic baseline as the RX 580 numbers in the top-level README,
minus ~10–15 % from the narrower die: **~2 fps busy streets / ~4 fps ground
at 720p FSR Ultra Performance**, before these switches. After them, the
target is double-digit fps in the opening area — still experimental.
