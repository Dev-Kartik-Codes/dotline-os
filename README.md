# Dotline OS &nbsp; [![bluebuild](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/build.yml/badge.svg)](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/build.yml) [![validate](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/validate.yml/badge.svg)](https://github.com/Dev-Kartik-Codes/dotline-os/actions/workflows/validate.yml)

**Dotline OS** is an immutable, security-first, ultra-minimal Linux operating system built with **BlueBuild / `bootc`** on top of **Fedora 45 Kinoite** (Wayland-only KDE Plasma 6.8, stripped for low compute & memory usage).

It combines:
- **macOS-inspired restraint & security:** immutable read-only OS image, Sigstore `cosign` verification, SELinux enforcing, Landlock + Flatpak/Bubblewrap sandboxing, USBGuard, NTS authenticated time, DoT/DNSSEC DNS, and `bootc` `kargs` hardening.
- **Nothing-inspired industrial minimalism:** void-black/monochrome palette, single-purpose `#D71921` crimson status accent, zero compositor blur overhead, and the open-licensed **`Doto`** variable dot-matrix typeface (`OFL-1.1`).
- **Low-RAM speed & AAA gaming:** `zram` (`zstd` + tuned `vm.swappiness=120`), `BBR` + `CAKE` networking, `/dev/ntsync` for Wine 11 / Proton 11, `sched_ext` (`scx_lavd` / `scx_rusty`), `GameMode`, `Gamescope`, and low-latency `PipeWire`.

---

## Image Profiles

Rather than forcing contradictory security and gaming flags into one broken image, Dotline OS builds **four focused OCI images** from shared modular recipes (`recipes/common/`):

| Image | Base / Kernel | Allocator Policy | Anti-Cheat (EAC Linux v2) | Target Use Case |
| :--- | :--- | :--- | :---: | :--- |
| **`dotline-core`** *(default)* | Fedora Kinoite **45** signed kernel (`lockdown=integrity`, `BPF LSM`, `kexec` off, IOMMU on) | **Tiered:** `hardened_malloc` via `dotline-harden` launcher for browsers/parsers; `glibc` for games | **Ready** *(verify with `dotline-check-anticheat`)* | Daily driver, dev, AMD/Intel AAA & multiplayer gaming |
| **`dotline-core-nvidia`** | Fedora Kinoite **45** `nvidia-open` signed image | **Tiered** (same as `dotline-core`) | **Ready** | RTX / modern NVIDIA Open GPU systems |
| **`dotline-turbo`** | Fedora Kinoite **45** + **`kernel-cachyos-lto`** (`x86-64-v3`, BORE, `init_on_alloc=0`) | `glibc` default; opt-in `dotline-harden` | **No** *(non-well-known kernel key)* | Maximum compute, low-spec 4–8 GB laptops, offline/single-player gaming |
| **`dotline-vault`** | Fedora Kinoite **45** (`ia32_emulation=0`, `nosmt=force`, `lockdown=confidentiality`, `init_on_alloc/free=1`) | **Global** `hardened_malloc` (`with-standard-malloc` escape hatch) | **No** *(32-bit & BPF kernel reads disabled)* | High-security desktop, privacy-first browsing |

> **Important Note on `dotline-core` vs. `image-version`:** Every recipe pins an explicit Fedora major version (`image-version: 45`) instead of floating `:latest`. Major Fedora version upgrades happen only via deliberate PRs—never silently overnight.

---

## Installation & Switching

### Via `bootc` (Recommended on Fedora 44/45+)

1. Switch to the image (first pull installs Dotline's signing keys and policies):
   ```bash
   sudo bootc switch ghcr.io/dev-kartik-codes/dotline-core:45
   sudo systemctl reboot
   ```
2. Enforce cryptographic signature verification on all future updates:
   ```bash
   sudo bootc switch --enforce-container-sigpolicy ghcr.io/dev-kartik-codes/dotline-core:45
   sudo systemctl reboot
   ```

*(Replace `dotline-core` with `dotline-core-nvidia`, `dotline-turbo`, or `dotline-vault` as needed.)*

### Legacy `rpm-ostree` (Older Atomic Installs)

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/dev-kartik-codes/dotline-core:45
systemctl reboot
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/dev-kartik-codes/dotline-core:45
systemctl reboot
```

### Verify Image Signature Manually

```bash
cosign verify --key cosign.pub ghcr.io/dev-kartik-codes/dotline-core:45
```

---

## Built-In Dotline Utilities

- **`dotline-check-anticheat`** — Audits your running system against Epic's **Easy Anti-Cheat Linux v2** requirements (Secure Boot, TPM 2.0, IOMMU without passthrough, `lockdown=integrity`, `kexec_load_disabled`, BPF LSM, `/dev/ntsync`).
- **`dotline-harden <cmd>`** — Launches a network-facing or untrusted app with GrapheneOS `hardened_malloc` (preferring the `light` build when available).
- **`dotline-run <cmd>`** — Runs a local CLI/third-party binary inside a lightweight sandbox (`bubblewrap` with dropped caps, isolated `/tmp`, restricted host access).
- **`dotline-game-mode <cmd>`** — Launches a game under `gamemoderun`, attempts `scx_lavd` activation when `sched_ext` is available, and restores normal desktop settings on exit.

---

## Repository Structure

```text
.
├── .github/workflows/
│   ├── build.yml                    # Daily & PR BlueBuild matrix (core, nvidia, turbo, vault)
│   └── validate.yml                 # YAML, JSON, SVG, shellcheck, WCAG AA, LF, version-pin audit
├── recipes/
│   ├── common/                      # Reusable modules included via from-file
│   │   ├── base-tuning.yml          # zram, sysctl, dracut trim, masked daemons
│   │   ├── security-common.yml      # USBGuard, chrony NTS, Unbound, Flatpak >=1.16.4 hardening
│   │   ├── gaming-common.yml        # NTSYNC, scx-scheds, GameMode, Gamescope, MangoHud, PipeWire
│   │   └── ui-dotline.yml           # Inter, JetBrains Mono, Doto, stripped Plasma 6.8 theme
│   ├── dotline-core.yml             # Flagship signed Fedora/OGC-compatible daily + gaming image
│   ├── dotline-core-nvidia.yml      # Flagship image on fedora-kinoite-nvidia-open
│   ├── dotline-turbo.yml            # CachyOS LTO x86-64-v3 kernel (no BlueBuild akmods!)
│   └── dotline-vault.yml            # Maximum-hardening image (no 32-bit, global hardened_malloc)
├── files/
│   ├── scripts/                     # Build-time hardening & stripping scripts
│   └── system/                      # Files copied into / (sysctl, PipeWire, themes, Doto, CLI tools)
└── cosign.pub                       # Public Sigstore cosign verification key
```

---

## Local Testing & Verification

Do **not** ship visual or kernel changes blind from CI alone:
1. Pull or build a local disk image / ISO via [BlueBuild ISO docs](https://blue-build.org/how-to/generate-iso/#_top) (GitHub Releases caps individual files at 2 GiB, so host full ISOs externally with SHA-256 + `cosign` signatures).
2. Boot in **QEMU/KVM** (with OVMF UEFI + `swtpm` TPM 2.0 emulation) or **VirtualBox** (4–6 GB RAM) to verify:
   - `systemd-analyze` & `systemd-analyze critical-chain`
   - Idle RAM via `free -m` after login (target: **≤ 650 MB** stripped Plasma 6.8)
   - `dotline-check-anticheat` output & `Doto` dot-matrix clock widget rendering
   - Panel/dialog 9-patch border sharpness & WCAG contrast

## Mandatory 2026 Security Baseline Notes
- Ensure your base Fedora 45 image carries **`bootc >= 1.17.5`** inside any sealed `composefs`/UKI initramfs (`CVE-2026-137035`, `CVE-2026-137036`), **`Flatpak >= 1.16.4`** (`CVE-2026-34078`), and current stable kernels covering **Landlock** (`CVE-2026-89560`, `CVE-2026-72183`) and **THP `MADV_FREE` dirty-bit** fixes.
- Daily rebuilds keep whole stable releases current rather than cherry-picking patches.

## Typography & Licensing
- Source code and original scripts: **Apache-2.0** (inherited repo license) / **GPL-3.0-or-later** for Plasma style & applet assets (noted in `metadata.json`).
- **Dotline OS** uses **zero proprietary Nothing assets** (`NDot`, `NType 82`, `Lettera Mono LL`). Display dot-matrix typography uses **`Doto`** by Oliver Lalan (**SIL Open Font License 1.1**, bundled in `files/system/usr/share/fonts/doto/`), paired with **`Inter`** and **`JetBrains Mono`**.
