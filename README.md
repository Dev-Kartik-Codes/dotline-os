# Dotline OS &nbsp; [![bluebuild](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/build.yml/badge.svg)](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/build.yml) [![validate](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/validate.yml/badge.svg)](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/validate.yml)

**Dotline OS** is an immutable, security-first, ultra-minimal Linux operating system built with **BlueBuild / `bootc`** on top of **Fedora 45 Kinoite** — crafted to feel effortless for **both macOS and Windows users**, blazing fast for **software engineers**, and lean enough to squeeze maximum gaming performance out of **flagship rigs and decade-old PCs alike**.

## Two Built-In Wayland Sessions (Pick at Login)
- **Plasma (Wayland) — Stripped KDE Plasma 6.8:** ~450–650 MB idle, crisp XWayland fractional scaling, native HDR/VRR/tearing, and the **`org.dotline.dotclock`** widget rendered with the bundled **`Doto`** OFL variable dot-matrix font.
- **Dotline Lite (`labwc` + `waybar` + `fuzzel` + `mako`):** **~80–150 MB idle**, monochrome void `#0C0C0C` + `#D71921` crimson signal hairlines, Spotlight-style launcher (`Alt+Space` / `Super+Space`), half-screen tiling, and zero animations.

## 5 Focused OCI Image Profiles (`recipes/`)

| Image | Kernel / ISA Floor | Allocator & Memory | Anti-Cheat (EAC Linux v2) | Best For |
| :--- | :--- | :--- | :---: | :--- |
| **`dotline-core`** *(default)* | Fedora Kinoite **45** signed kernel (`lockdown=integrity`, `BPF LSM`, IOMMU on, `kexec` off) | **Tiered:** `hardened_malloc` via `dotline-harden`; `zram` (`zstd`, `swappiness=120`) | **Ready** | Daily driver, dev, AMD/Intel AAA & multiplayer gaming |
| **`dotline-core-nvidia`** | Fedora Kinoite **45** `nvidia-open` signed image | **Tiered** (same as `dotline-core`) | **Ready** | Modern RTX / NVIDIA Open GPU rigs |
| **`dotline-turbo`** | **`kernel-cachyos-lto` 7.4** (`x86-64-v3`, BORE, `init_on_alloc=0`) | `glibc` default; `zram` (`zstd`) | **No** *(non-well-known key)* | Heavy compute & max offline/SP gaming on 2013+ CPUs |
| **`dotline-legacy`** | **`kernel-cachyos-lts` 6.18** (**`x86-64-v2` safe!**) | **`lz4` zram** (low CPU) + `Dotline Lite` | **No** | **Decade-old (2008–2012+) & 4–8 GB PCs** lacking AVX2 |
| **`dotline-vault`** | Fedora Kinoite **45** (`ia32_emulation=0`, `nosmt=force`, `lockdown=confidentiality`) | **Global `hardened_malloc`** | **No** | High-security, privacy-first workstation |

> Every recipe pins `image-version: 45` instead of floating `:latest`, and daily rebuilds pick up whole-release Fedora kernel/security updates.

## Deep Guides
- **[docs/DEV_AND_ERGONOMICS.md](docs/DEV_AND_ERGONOMICS.md)** — `dotline-ergonomics {macos|windows|dotline}`, rootless `dotline-dev` Distrobox containers (`rust`, `web`, `python`, `cpp`), `mold` linker, and `Dotline Lite` shortcuts.
- **[docs/LEGACY_HARDWARE.md](docs/LEGACY_HARDWARE.md)** — Honest guide for running demanding games on aging `x86-64-v2`/`v3` hardware, `Gamescope` FSR 1.0 upscaling, `PROTON_USE_WINED3D`, and CPU mitigation trade-offs.

## Built-In CLI Tools
- **`dotline-ctl`** — Unified interactive control center (also available in app launcher) for status, anti-cheat, ergonomics, `sched_ext`, USBGuard setup, and dev containers.
- **`dotline-doctor`** — Detects CPU ISA level (`x86-64-v1/v2/v3/v4`), recommends the right Dotline image, and audits `zram`, `MGLRU`, `THP`, `inotify`, `ulimit -n`, I/O schedulers, `NTSYNC`, `sched_ext`, and EAC v2.
- **`dotline-ergonomics <macos|windows|dotline>`** — Adapts scroll direction, launcher shortcuts, and motion feel for Mac or Windows users.
- **`dotline-dev <list|up|stop> [name]`** — Launches isolated rootless dev environments (`rust`, `web`, `python`, `cpp`).
- **`dotline-check-anticheat`** — Audits all 7 Epic Easy Anti-Cheat Linux v2 invariants.
- **`dotline-harden [--strict] <cmd>`** — Selective GrapheneOS `hardened_malloc` launcher.
- **`dotline-run [--offline] [--rw <dir>] <cmd>`** — Unprivileged `bubblewrap` sandbox wrapper.
- **`dotline-game-mode <cmd>`** — `gamemoderun` + best-effort `scx_lavd` / `scx_rusty` BPF scheduler switching.

## Installation & Verification

```bash
# Recommended (bootc on Fedora 44/45+):
sudo bootc switch ghcr.io/dev-kartik-codes/dotline-core:45
sudo systemctl reboot
sudo bootc switch --enforce-container-sigpolicy ghcr.io/dev-kartik-codes/dotline-core:45
sudo systemctl reboot

# Verify image signature manually:
cosign verify --key cosign.pub ghcr.io/dev-kartik-codes/dotline-core:45

# Build and boot a local ISO/qcow2 before shipping:
./scripts/build-netinst-iso.sh dotline-core
./scripts/build-iso.sh ghcr.io/dev-kartik-codes/dotline-core:45 qcow2
./scripts/qemu-smoke-test.sh build-output/qcow2/disk.qcow2
```

> **Testing in VirtualBox / fresh install?** Download the interactive ~1.2 GiB netinstall ISO (`dotline-core-45-netinst.iso`) from the **`iso-45` GitHub Release** (built via `.github/workflows/build-iso.yml`). Enable **EFI**, give the VM **4+ GB RAM**, **30+ GB disk**, **VMSVGA / 128 MB VRAM**, and walk through Fedora's graphical installer to pick your disk and user account.

*(Replace `dotline-core` with `dotline-core-nvidia`, `dotline-turbo`, `dotline-legacy`, or `dotline-vault` as detected by `dotline-doctor`.)*

## Verified Live Image Versions (Dec 29, 2026)
- **Base:** Fedora 45.20261228.0 (Kinoite), **Kernel `7.3.11-300.fc45.x86_64`** (`ntsync.ko.xz`)
- **`dotline-turbo` kernel:** **`kernel-cachyos-lto-7.4.0-5.cachyos1.lto.fc45.x86_64`** (`ntsync.ko.zst`, `0600` `initramfs.img`)
- **`dotline-legacy` kernel:** **`kernel-cachyos-lts-6.18.70-1.cachylts1.fc45.x86_64`** (`x86-64-v2` safe, `ntsync.ko.zst`, `lz4` zram, `0600` `initramfs.img`)
- **`dotline-vault` allocator:** **`/usr/lib64/libhardened_malloc.so`** active via `/etc/ld.so.preload` (verified mapped in `/proc/self/maps` across `jq`, `python3`, `git`, `rg`, `mold`, `flatpak`, `bootc`, `podman`, `nvim`, `dnf5`)
- **Desktop & Dev:** KDE Plasma **`6.8.4`**, `labwc` **`0.20.2`**, Mesa **`26.3.3`**, `gamescope` **`3.16.31`**, `scx-scheds` **`1.1.5`**, `mold` **`2.41.0`**, `foot` **`1.29.0`**, `git` **`2.98.0`**, `podman` **`6.2.1`**, `python` **`3.15.3`**, `nvim` **`0.13.0`**, `ripgrep` **`16.0.0`**
- **Security gates:** `Flatpak 1.18.6` (**`CVE-2026-34078` patched**); `dotline-core:45-local` & `dotline-vault:45-local` verified against `bootc container lint`. Note: base Fedora 45 currently ships **`bootc 1.17.1`** (safe on standard `ostree` boots; upgrade to `bootc >= 1.17.5` before enabling sealed `composefs` UKI boots for `CVE-2026-137035/36`).

## Typography & Licensing
- **Apache-2.0** (repository & scripts) / **GPL-3.0-or-later** (Plasma theme, LookAndFeel, applet).
- **Zero proprietary Nothing assets:** Uses **`Doto`** by Oliver Lalan (**SIL OFL 1.1**, bundled in `files/system/usr/share/fonts/doto/`), **`Inter`**, and **`JetBrains Mono`**.
