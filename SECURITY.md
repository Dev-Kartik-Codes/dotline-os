# Security Policy

## Supported Versions

Only the current pinned Fedora **45** image builds on `main` receive security updates (rebuilt daily at `06:00 UTC` via `.github/workflows/build.yml` to pick up whole-release Fedora kernel and userland fixes):

| Profile | Image Tag | Security Updates |
| :--- | :--- | :---: |
| `dotline-core` | `ghcr.io/dev-kartik-codes/dotline-core:45` | Daily rebuild |
| `dotline-core-nvidia` | `ghcr.io/dev-kartik-codes/dotline-core-nvidia:45` | Daily rebuild |
| `dotline-turbo` | `ghcr.io/dev-kartik-codes/dotline-turbo:45` | Daily rebuild |
| `dotline-legacy` | `ghcr.io/dev-kartik-codes/dotline-legacy:45` | Daily rebuild |
| `dotline-vault` | `ghcr.io/dev-kartik-codes/dotline-vault:45` | Daily rebuild |

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for unpatched security vulnerabilities or credential leaks.

- Use GitHub **Private Vulnerability Reporting** on this repository (Security → Advisories → Report a vulnerability), or contact `@Dev-Kartik-Codes` privately before public disclosure.
- Include the affected image profile (`dotline-doctor --json`), kernel version, reproduction steps, and expected vs. actual security boundary.

## Image Signature Verification

Verify downloaded OCI images against the repository's public key ([`cosign.pub`](cosign.pub)):

```bash
cosign verify --key cosign.pub ghcr.io/dev-kartik-codes/dotline-core:45
```

After switching onto Dotline OS, enforce signature verification for subsequent updates:

```bash
sudo bootc switch --enforce-container-sigpolicy ghcr.io/dev-kartik-codes/dotline-core:45
```

## Tracked Security Gates & Invariants

- **Never pin floating `:latest` base images** — all 5 recipes pin `image-version: 45`.
- **`Flatpak >= 1.16.4` (`CVE-2026-34078`):** Live Fedora 45 images ship `1.18.6` (patched).
- **`bootc >= 1.17.5` (`CVE-2026-137035/36`):** Applies to sealed `composefs` UKI boots. Base Fedora 45 currently ships `1.17.1` (standard `ostree` boots remain unaffected); do not enable sealed `composefs` UKI boots until Fedora updates `bootc` to `>= 1.17.5`.
- **USBGuard:** Installed but intentionally **not** auto-enabled at boot until the user generates `/etc/usbguard/rules.conf` (`dotline-ctl usbguard`) to prevent keyboard/mouse lockout.
- **Anti-Cheat vs. Hardening Split:** `dotline-vault` enforces `ia32_emulation=0`, `nosmt=force`, `lockdown=confidentiality`, and global `hardened_malloc`. Keep those out of `dotline-core` / `dotline-core-nvidia` so signed-kernel EAC Linux v2 and 32-bit Proton/Wine stay functional.
