# Contributing to Dotline OS

Thank you for helping improve Dotline OS. Because this repository builds bootable immutable operating system images, every change must pass static validation and keep profile invariants intact.

## Local Setup & Checks

Run the full validation suite before opening a pull request:

```bash
pytest -v tests/
find files scripts -type f \( -name '*.sh' -o -path 'files/system/usr/bin/*' \) -print0 | xargs -0 -r -n1 bash -n
find files scripts -type f \( -name '*.sh' -o -path 'files/system/usr/bin/*' \) -print0 | xargs -0 -r shellcheck -S warning
find files -name '*.json' -print0 | xargs -0 -r -n1 jq empty
find files \( -name '*.svg' -o -name '*.xml' \) -print0 | xargs -0 -r -n1 xmllint --noout
```

## Non-Negotiable Repository Rules

1. **Pin Fedora major versions** (`image-version: 45`) and keep recipe `description:` as a single-line quoted string (BlueBuild `0.9.44` emits `LABEL org.opencontainers.image.description="..."`).
2. **LF line endings only** in `files/`, `recipes/`, `scripts/`, and `tests/`.
3. **Zero proprietary Nothing assets** — only use open-licensed fonts (`Doto` OFL-1.1, `Inter`, `JetBrains Mono`).
4. **WCAG AA contrast (`>= 4.5:1`)** for all foreground/active/link colors in `DotlineDark.colors` and `DotlineLight.colors`.
5. **Respect profile boundaries:**
   - Do not add `akmods` to custom-kernel profiles (`dotline-turbo`, `dotline-legacy`).
   - Do not add `common/gaming-common.yml` to `dotline-vault`.
   - Do not auto-enable `usbguard.service` without a user-generated policy.
6. **Honest hardware claims:** Only publish benchmark scores, FPS numbers, or idle RAM figures measured on booted hardware or KVM VMs (never estimates).

## Testing Images & Booting Locally

```bash
# Build a QCOW2 or ISO from a published or local Podman OCI image
./scripts/build-iso.sh ghcr.io/dev-kartik-codes/dotline-core:45 qcow2

# Boot with QEMU + OVMF (KVM automatically used when /dev/kvm is accessible)
./scripts/qemu-smoke-test.sh build-output/qcow2/disk.qcow2

# Collect system & micro-benchmark telemetry inside Dotline OS
dotline-doctor --json
./scripts/bench-dotline.sh
```

## Pull Request Workflow

1. Branch from `main` (e.g., `fix/...` or `feat/...`).
2. Keep PRs focused and include regression tests in `tests/test_dotline.py`.
3. Open a PR against `main`. CI runs `validate.yml` on all PRs and builds all 5 `bluebuild` profiles (`pr-<num>-45`) whenever non-Markdown files change.
