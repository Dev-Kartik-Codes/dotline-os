# Running Heavy Games on Decade-Old Hardware — Engineering Reality & Guide

No operating system can invent missing GPU shader cores, VRAM, ray-tracing silicon, or CPU instruction sets (`AVX2`/`F16C`) that a 10–15-year-old processor physically lacks.

What **Dotline OS** *can* do is remove virtually every megabyte and CPU cycle of OS bloat that cripples Windows 11 on older PCs, giving aging hardware maximum headroom:

## 1. Pick the Right Microarchitecture Image (`dotline-doctor` checks this automatically)

| CPU Era / Examples | ISA Level | Use This Image | Why |
| :--- | :--- | :--- | :--- |
| **2008–2012** (Core 2 / Nehalem / Sandy Bridge i5-2500K / Ivy Bridge i7-3770K / FX) | **`x86-64-v2`** | **`dotline-legacy`** | Uses **`kernel-cachyos-lts` (6.18 LTS)** compiled safely for `v2`. Running `v3` (`dotline-turbo`) binaries would crash with `SIGILL`! |
| **2013+** (Haswell i5-4690K / Skylake / Ryzen 1000–9000) | **`x86-64-v3`** | **`dotline-core`** or **`dotline-turbo`** | Supports AVX2/FMA/BMI2. Use `dotline-core` if you play EAC Linux v2 multiplayer titles; use `dotline-turbo` (`kernel-cachyos-lto` 7.4) for max offline/single-player speed. |

## 2. Reclaim 1–4 GB RAM & Background CPU Immediately
- At the **SDDM login screen**, select **`labwc` (Dotline Lite)** instead of Plasma: drops desktop overhead to **~80–150 MB** idle vs ~3–5+ GB on Windows 11.
- **`zram` with `lz4`** (`dotline-legacy` default) stretches 4–8 GB RAM while spending far fewer CPU cycles compressing pages than `zstd`.
- **`ananicy-cpp` + `cachyos-ananicy-rules`** keeps active game render threads prioritized above background browsers/updaters.
- **Storage-aware I/O schedulers:** HDDs automatically get `bfq` so UI and game audio don't stutter during asset streaming; SATA SSDs get `mq-deadline`; NVMe gets `none`.
- **Huge shader cache (`MESA_SHADER_CACHE_MAX_SIZE=12G`)** prevents constant shader eviction/stutter.

## 3. GPU & Upscaling Rules for Older Cards
- **Vulkan 1.3 capable (RX 400+, GTX 1000+, Intel Arc/newer iGPU):** Launch games via `dotline-game-mode` and consider **Gamescope spatial/FSR 1.0 upscaling** (`gamescope -W 1920 -H 1080 -w 1280 -h 720 -F fsr -- <game>`) — huge FPS boost with minimal GPU cost!
- **Pre-Vulkan / DX10–11 era GPUs (older Intel HD / GTX 600–700 / TeraScale):** Proton's Vulkan translation (`DXVK`/`VKD3D`) may not run; use per-game launch option `PROTON_USE_WINED3D=1 %command%` as a compatibility fallback (lower FPS than Vulkan, so run 720p/low).

## 4. Optional Risk-Aware CPU Mitigation Knob (Offline Legacy Only)
Hardware mitigations for Spectre/Meltdown (`PTI`/retpolines) can cost **5–30%** syscall overhead on older Intel Ivy Bridge/Haswell CPUs. Dotline OS **leaves mitigations ON by default** for security. Only on an **air-gapped / offline single-player retro rig** should you ever consider experimenting manually with `rpm-ostree kargs --append-if-missing=mitigations=off` (and undo immediately when browsing the web).
