using System.Globalization;
using System.IO;
using System.Security.Principal;
using System.Text;
using ViRuntimeLauncher.Models;

namespace ViRuntimeLauncher.Services;

public readonly record struct WatchdogThresholds(
    double MaxPrivateGb,
    double MinFreeRamGb,
    double MinCommitHeadroomGb);

public sealed record LaunchPlan(
    string ModeLabel,
    string ExecutablePath,
    string WorkingDirectory,
    IReadOnlyList<string> Arguments,
    IReadOnlyDictionary<string, string> EnvironmentVariables,
    WatchdogThresholds Watchdog,
    bool LowPriority,
    string LogDirectory,
    string LogFilePath);

public static class LaunchPlanBuilder
{
    public const string GameExecutableName = "game_scarlett_master.exe";
    public const string DefaultPatchSpec = "0x28d0d60=31c0c3:ffc9f7c1f7ffffff0f94c0c3";

    /// <summary>RX 570 live switches written when no rx570\live.txt ships next to the launcher.</summary>
    private const string Rx570LiveDefaults = """
        # RX 570 live switches (victory-rx570). Apply ~1 s after save.
        ei_merge=2
        ei_flat=1
        ei_flat_sort=1
        indirect_window=1
        mesh_batch=8
        batch_state=1
        port_guard=1
        port_journal=1
        copy_fast=1
        find_fix=1
        prep_cache_keep=1
        list_views=1
        sync_needed=1
        evict_throttle=1
        join_barriers=1
        work_pool=1
        gi_standin=1
        gi_standin_skip=1
        tex_cap=512
        tex_cap_pressure=1
        vram_gate=1024
        mirror_fast=0
        async_submit=0
        gpu_timing=0
        """;

    private static string? WriteEmbeddedRx570LiveFile()
    {
        try
        {
            string dir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "OldWolf");
            Directory.CreateDirectory(dir);
            string path = Path.Combine(dir, "live_rx570.txt");
            File.WriteAllText(path, Rx570LiveDefaults.Replace("\n", "\r\n"));
            return path;
        }
        catch
        {
            return null;
        }
    }

    public static bool IsRunningAsAdministrator()
    {
        try
        {
            using var identity = WindowsIdentity.GetCurrent();
            var principal = new WindowsPrincipal(identity);
            return principal.IsInRole(WindowsBuiltInRole.Administrator);
        }
        catch
        {
            return false;
        }
    }

    public static bool IsValidGameFolder(string? folder) =>
        !string.IsNullOrWhiteSpace(folder) &&
        File.Exists(Path.Combine(folder, GameExecutableName));

    public static LaunchPlan BuildPlayPlan(LauncherSettings settings, RuntimeBuildInfo build, bool basicMode = false)
    {
        string rpfRoot = RuntimeBuilds.RpfViewerRoot;
        string bootDir = Path.Combine(rpfRoot, "boot");
        string logsRoot = RuntimeBuilds.LogsRoot;
        string victoryToml = Path.Combine(rpfRoot, "devtools", "ext", "victory", "victory.toml");
        string? skipFile = RuntimeBuilds.SupportFile("amd_skip.txt", "victory_amd_skip.txt");
        string skipPipelines = skipFile is not null ? File.ReadAllText(skipFile).Trim() : string.Empty;
        string gameExe = Path.Combine(settings.GameFolder, GameExecutableName);
        bool useSeriesS = basicMode || settings.SeriesSProfile;
        string consoleArg = useSeriesS ? "series-s" : "series-x";
        string? ffxDir = RuntimeBuilds.FidelityFxDir();

        var env = new SortedDictionary<string, string>(StringComparer.Ordinal);
        if (File.Exists(victoryToml) && !RuntimeBuilds.IsPortable)
        {
            env["VICTORY_CONFIG"] = victoryToml;
        }
        else
        {
            env["VICTORY_CACHE_DIR"] = build.CacheDirectory;
        }

        if (build.Id == BuildProfileId.Rx580Av)
        {
            // Mirrors boot\av1_start.ps1 (avatarmanz / CGBJ "pareto-residency" + RX 580 parts)
            env["VICTORY_AMBIENT_AIR"] = "1.5";
            env["VICTORY_TEXTURE_NO_WAIT"] = "1";
            env["VICTORY_RELAY"] = "2";
            env["VICTORY_WIDE_BACK"] = "1";
            env["VICTORY_CARD_REHASH_RUNS"] = "1";
            env["VICTORY_JOIN_COPIES"] = "1";
            env["VICTORY_INDIRECT_WINDOW"] = "1";
            env["VICTORY_RELAY_COPY"] = "1";
            env["VICTORY_CARD_STEPS"] = "2";
            env["VICTORY_INDIRECT_BATCH"] = "2";
            env["VICTORY_MAP_THREADS"] = "1";
            env["VICTORY_CARD_AWAKE"] = "1";
            env["VICTORY_SHOW_AFTER"] = "1";
            env["VICTORY_AMBIENT"] = "0.8";
            env["VICTORY_THIN"] = "1";
            env["VICTORY_JOIN_PARTS"] = "8";
            env["VICTORY_UPLOAD_AHEAD"] = "1";
            env["VICTORY_CARD_BUFFERS_MIN_KB"] = "64";
            env["VICTORY_D3D12_DRED"] = "light";
            env["VICTORY_PIPELINE_BOOK"] = "1";
            env["VICTORY_LIVE_FILE"] = Path.Combine(bootDir, "av_live.txt");

            env["VICTORY_MESH_FALLBACK"] = "1";
            env["VICTORY_WAVE32_HALVES"] = "1";
            env["VICTORY_MESH_POOL_MB"] = "8";
            env["VICTORY_MESH_INDIRECT_MB"] = "8";
            env["VICTORY_SHADER_LOOP_LIMIT"] = "256";
            env["VICTORY_PATCH"] = DefaultPatchSpec;
            env["VICTORY_CACHE_DIR"] = build.CacheDirectory;
            env["VICTORY_CONFIG"] = victoryToml;

            // Extra volumetric local-light gather CS skips from boot\av1_start.ps1
            const string avExtraSkips = "9c15f00bc28065f6,dafaedf3b3cf3c09";
            if (string.IsNullOrEmpty(skipPipelines))
            {
                skipPipelines = avExtraSkips;
            }
            else if (!skipPipelines.Contains("9c15f00bc28065f6", StringComparison.OrdinalIgnoreCase))
            {
                skipPipelines = $"{skipPipelines},{avExtraSkips}";
            }
        }
        else
        {
            // RX 570 profile (main-fps lineage, tuned for Polaris 20 / 8 GB).
            // Same base as boot\mainfps_start.ps1 plus the GCN wins that ship
            // off by default: ei_merge/ei_flat (city GPU ~340→200 ms), the
            // port_* CPU cuts, copy_fast, and a 512 texture cap for 8 GB VRAM.
            env["VICTORY_SHADER_LOOP_LIMIT"] = "256";
            env["VICTORY_WAVE32_HALVES"] = "1";
            env["VICTORY_MESH_POOL_MB"] = "8";
            env["VICTORY_MESH_INDIRECT_MB"] = "8";
            env["VICTORY_TEXTURE_MIP_DROP"] = "3"; // was 2: drop one more mip on ≥1024²
            env["VICTORY_GI_STANDIN"] = "1";
            env["VICTORY_GI_STANDIN_SKIP"] = "1";
            env["VICTORY_SKIP_MOVIES"] = "1";
            env["VICTORY_ROOT_VIEW_LENIENT"] = "1";
            env["VICTORY_INDIRECT_REST"] = "0";
            env["VICTORY_SHOW_AFTER"] = "1";
            env["VICTORY_WINDOW_MAX"] = "1280x720";
            env["VICTORY_SWAPCHAIN_MAX"] = "1280x720";
            env["VICTORY_SPARE_LISTS"] = "256";
            env["VICTORY_ALLOCATOR_RENEW_EVERY"] = "64";
            env["VICTORY_THIN"] = "0";
            env["VICTORY_FRAME_GEN"] = "0";
            env["VICTORY_OVERLAY"] = "hidden"; // Ctrl+Alt+0 shows the switch box
            env["VICTORY_PATCH"] = DefaultPatchSpec;

            // --- RX 570: mesh-fallback draw merging (hot path on GCN) ---
            env["VICTORY_EI_MERGE"] = "2";       // same-roots + user_data
            env["VICTORY_EI_FLAT"] = "1";        // one compute + one draw per run
            env["VICTORY_EI_FLAT_SORT"] = "1";   // strict reorder to merge interleaved draws
            env["VICTORY_INDIRECT_WINDOW"] = "1";
            env["VICTORY_MESH_BATCH"] = "8";

            // --- RX 570: CPU-side ports (README: CPU is the main limit) ---
            env["VICTORY_PORT_GUARD"] = "1";     // ~2 ms/frame
            env["VICTORY_PORT_JOURNAL"] = "1";   // ~1–3 ms/frame
            env["VICTORY_COPY_FAST"] = "1";      // copy_sub + copy_lazy + copy_budget
            env["VICTORY_FIND_FIX"] = "1";       // O(log N) shadow find
            env["VICTORY_PREP_CACHE_KEEP"] = "1";
            env["VICTORY_LIST_VIEWS"] = "1";
            env["VICTORY_SYNC_NEEDED"] = "1";
            env["VICTORY_EVICT_THROTTLE"] = "1";
            env["VICTORY_JOIN_BARRIERS"] = "1";
            env["VICTORY_WORK_POOL"] = "1";      // auto (cores-2).clamp(2,4)

            // --- RX 570: 8 GB VRAM pressure ---
            env["VICTORY_TEX_CAP"] = "512";
            env["VICTORY_TEX_CAP_PRESSURE"] = "1";
            env["VICTORY_VRAM_GATE"] = "1024";   // keep 1 GiB free below budget

            string? live = RuntimeBuilds.SupportFile("live.txt", "live_rx570.txt");
            if (live is null)
            {
                live = RuntimeBuilds.SupportFile("live.txt", "live_mainfps.txt");
            }
            if (live is null)
            {
                // No packaged file (dev tree): materialize the RX 570 defaults.
                live = WriteEmbeddedRx570LiveFile();
            }
            if (live is not null)
            {
                env["VICTORY_LIVE_FILE"] = live;
            }

            // Without the FidelityFX DLLs some Polaris users got a black 3D screen.
            if (ffxDir is not null)
            {
                env["VICTORY_FSR"] = "ultra-performance";
                env["VICTORY_FIDELITYFX_DIR"] = ffxDir;
            }
        }

        if (!string.IsNullOrEmpty(skipPipelines))
        {
            env["VICTORY_SKIP_PIPELINES"] = skipPipelines;
        }

        if (basicMode)
        {
            // Basic mode = the tested rx580-main-fps setup; Performance only drops the FSR input size further.
            env["VICTORY_AUDIO"] = "off";
            if (ffxDir is not null)
            {
                env["VICTORY_FIDELITYFX_DIR"] = ffxDir;
                env["VICTORY_FSR"] = settings.BasicQuality == QualityPreset.Performance ? "ultra-performance" : "performance";
            }
        }
        else
        {
            // Advanced mode per-switch toggles
            if (settings.AudioOff)
            {
                env["VICTORY_AUDIO"] = "off";
            }

            if (settings.Fsr == FsrMode.Off)
            {
                env.Remove("VICTORY_FSR");
            }
            else
            {
                env["VICTORY_FSR"] = settings.Fsr == FsrMode.Performance ? "performance" : "ultra-performance";
            }

            env["VICTORY_FRAME_GEN"] = settings.FrameGeneration ? "1" : "0";

            if (ffxDir is not null && (settings.Fsr != FsrMode.Off || settings.FrameGeneration))
            {
                env["VICTORY_FIDELITYFX_DIR"] = ffxDir;
            }

            if (settings.CardCopiesAllBuffers)
            {
                env["VICTORY_CARD_ALL"] = "1";
            }
        }

        string stamp = DateTime.Now.ToString("HHmmss");
        string tag = build.Id == BuildProfileId.Rx580Av ? "av" : "main";
        string sessionDir = Path.Combine(logsRoot, $"victory_{tag}_{stamp}");
        string logFile = Path.Combine(sessionDir, "run.log");

        var args = new List<string>
        {
            "run",
            gameExe,
            "--execute",
            "--console",
            consoleArg,
        };

        return new LaunchPlan(
            ModeLabel: $"Play ({build.DisplayName})",
            ExecutablePath: build.ExePath,
            WorkingDirectory: build.WorkingDirectory,
            Arguments: args,
            EnvironmentVariables: env,
            Watchdog: new WatchdogThresholds(MaxPrivateGb: 28.0, MinFreeRamGb: 1.5, MinCommitHeadroomGb: 2.0),
            LowPriority: false,
            LogDirectory: sessionDir,
            LogFilePath: logFile);
    }

    public static LaunchPlan BuildWarmPlan(LauncherSettings settings, RuntimeBuildInfo build, int jobs = 4)
    {
        string rpfRoot = RuntimeBuilds.RpfViewerRoot;
        string bootDir = Path.Combine(rpfRoot, "boot");
        string victoryToml = Path.Combine(rpfRoot, "devtools", "ext", "victory", "victory.toml");
        string stamp = DateTime.Now.ToString("HHmmss");
        string tag = build.Id == BuildProfileId.Rx580Av ? "av" : "main";
        string logFile = Path.Combine(RuntimeBuilds.LogsRoot, $"warm_{tag}_{stamp}.log");

        // Mirrors boot\av_warm.ps1
        var env = new SortedDictionary<string, string>(StringComparer.Ordinal)
        {
            ["VICTORY_CACHE_DIR"] = build.CacheDirectory,
            ["VICTORY_SHADER_LOOP_LIMIT"] = "256",
            ["VICTORY_WAVE32_HALVES"] = "1",
            ["VICTORY_MESH_FALLBACK"] = "1",
        };

        if (File.Exists(victoryToml) && !RuntimeBuilds.IsPortable)
        {
            env["VICTORY_CONFIG"] = victoryToml;
        }

        List<string> args;
        if (build.Id == BuildProfileId.Rx580Av)
        {
            args =
            [
                "shaders",
                settings.GameFolder,
                "--jobs",
                jobs.ToString(),
                "--list",
                $"{logFile}.refused.txt",
            ];
        }
        else
        {
            // Mirrors boot\victory_warm_main.ps1: main-fps has no `shaders`/`warm` commands;
            // `translate --cache` fills the shader cache `run` reads (same cache keys as Play).
            env.Remove("VICTORY_MESH_FALLBACK");
            args = ["translate", "--cache", "--jobs", jobs.ToString(), settings.GameFolder];
        }

        return new LaunchPlan(
            ModeLabel: $"Step 1/2: Prepare Shaders ({build.DisplayName})",
            ExecutablePath: build.ExePath,
            WorkingDirectory: build.WorkingDirectory,
            Arguments: args,
            EnvironmentVariables: env,
            Watchdog: new WatchdogThresholds(MaxPrivateGb: 20.0, MinFreeRamGb: 3.0, MinCommitHeadroomGb: 2.0),
            LowPriority: true,
            LogDirectory: RuntimeBuilds.LogsRoot,
            LogFilePath: logFile);
    }

    public static LaunchPlan BuildPipelineWarmPlan(LauncherSettings settings, RuntimeBuildInfo build, int jobs = 3)
    {
        string rpfRoot = RuntimeBuilds.RpfViewerRoot;
        string bootDir = Path.Combine(rpfRoot, "boot");
        string victoryToml = Path.Combine(rpfRoot, "devtools", "ext", "victory", "victory.toml");
        string stamp = DateTime.Now.ToString("HHmmss");
        string tag = build.Id == BuildProfileId.Rx580Av ? "av" : "main";
        string logFile = Path.Combine(RuntimeBuilds.LogsRoot, $"pipewarm_{tag}_{stamp}.log");

        // Mirrors boot\av_pipe_warm.ps1
        var env = new SortedDictionary<string, string>(StringComparer.Ordinal)
        {
            ["VICTORY_CACHE_DIR"] = build.CacheDirectory,
            ["VICTORY_SHADER_LOOP_LIMIT"] = "256",
            ["VICTORY_WAVE32_HALVES"] = "1",
            ["VICTORY_MESH_FALLBACK"] = "1",
        };

        if (File.Exists(victoryToml) && !RuntimeBuilds.IsPortable)
        {
            env["VICTORY_CONFIG"] = victoryToml;
        }

        var args = new List<string>
        {
            "warm",
            "--used",
            "--jobs",
            jobs.ToString(CultureInfo.InvariantCulture),
        };

        return new LaunchPlan(
            ModeLabel: $"Step 2/2: Prepare Pipelines ({build.DisplayName})",
            ExecutablePath: build.ExePath,
            WorkingDirectory: build.WorkingDirectory,
            Arguments: args,
            EnvironmentVariables: env,
            Watchdog: new WatchdogThresholds(MaxPrivateGb: 20.0, MinFreeRamGb: 3.0, MinCommitHeadroomGb: 2.0),
            LowPriority: true,
            LogDirectory: RuntimeBuilds.LogsRoot,
            LogFilePath: logFile);
    }

    public static string FormatPrepareDryRun(
        LauncherSettings settings,
        RuntimeBuildInfo build,
        PipelineCacheInfo pipeCache,
        string? maskGameFolder = null,
        string? maskedReplacement = null)
    {
        var sb = new StringBuilder();
        var step1 = BuildWarmPlan(settings, build, jobs: 4);
        sb.Append(FormatDryRun(step1, maskGameFolder, maskedReplacement));
        sb.AppendLine();
        sb.AppendLine("# ----------------------------------------------------------------------");

        if (!pipeCache.HasKnownPipelines)
        {
            sb.AppendLine("# Step 2/2 — Pipeline warm: Play once to record effects, then prepare again");
            sb.AppendLine($"#   Missing: {Path.Combine(build.CacheDirectory, "pipelines", "known-pipelines.bin")}");
            sb.AppendLine("#   Once recorded, Step 2 runs (Idle priority, < 3 GB free RAM guard):");
            var preview = BuildPipelineWarmPlan(settings, build, jobs: 3);
            sb.AppendLine($"#   \"{preview.ExecutablePath}\" {string.Join(' ', preview.Arguments)}");
        }
        else
        {
            sb.AppendLine(string.Create(
                CultureInfo.InvariantCulture,
                $"# Step 2/2 — Pipeline warm (known-pipelines.bin present; skipped: {pipeCache.WarmBadCount:N0} unstable effects)"));
            var step2 = BuildPipelineWarmPlan(settings, build, jobs: 3);
            sb.Append(FormatDryRun(step2, maskGameFolder, maskedReplacement));
        }

        return sb.ToString();
    }

    public static string FormatDryRun(LaunchPlan plan, string? maskGameFolder = null, string? maskedReplacement = null)
    {
        bool masking = !string.IsNullOrEmpty(maskGameFolder) && !string.IsNullOrEmpty(maskedReplacement);
        string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);

        string Mask(string input)
        {
            if (!masking)
            {
                return input;
            }

            string result = input.Replace(maskGameFolder!, maskedReplacement!, StringComparison.OrdinalIgnoreCase);
            if (!string.IsNullOrEmpty(localAppData))
            {
                result = result.Replace(localAppData, "%LOCALAPPDATA%", StringComparison.OrdinalIgnoreCase);
            }

            return result;
        }

        var sb = new StringBuilder();
        sb.AppendLine($"# DRY RUN — {plan.ModeLabel} (not executed)");
        sb.AppendLine($"# Working dir : {Mask(plan.WorkingDirectory)}");
        sb.AppendLine($"# Log file    : {Mask(plan.LogFilePath)}");
        sb.AppendLine(
            string.Create(
                CultureInfo.InvariantCulture,
                $"# RAM watchdog: kill if private > {plan.Watchdog.MaxPrivateGb:0.#} GB, free RAM < {plan.Watchdog.MinFreeRamGb:0.#} GB, or commit headroom < {plan.Watchdog.MinCommitHeadroomGb:0.#} GB")
            + (plan.LowPriority ? " (Idle priority)" : string.Empty));
        sb.AppendLine();
        sb.AppendLine("# Environment (all existing VICTORY_* cleared first):");
        foreach (var (key, value) in plan.EnvironmentVariables)
        {
            string maskedVal = Mask(value);
            string displayValue = maskedVal.Length > 96
                ? $"{maskedVal[..44]}...{maskedVal[^20..]} ({maskedVal.Length} chars)"
                : maskedVal;
            sb.AppendLine($"  {key}={displayValue}");
        }

        sb.AppendLine();
        sb.AppendLine("# Command line:");
        sb.Append("  \"");
        sb.Append(Mask(plan.ExecutablePath));
        sb.Append('"');
        foreach (string rawArg in plan.Arguments)
        {
            string arg = Mask(rawArg);
            sb.Append(' ');
            sb.Append(arg.Contains(' ') ? $"\"{arg}\"" : arg);
        }

        sb.AppendLine();
        return sb.ToString();
    }
}
