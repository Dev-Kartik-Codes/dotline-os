#!/usr/bin/env bash
# Dotline OS — Turbo Kernel Swap (dotline-turbo only)
# Replaces Fedora's signed stock kernel with CachyOS LTO (BORE, x86-64-v3) from COPR.
# NOTE: Deliberately NOT compatible with Easy Anti-Cheat Linux v2 or BlueBuild akmods.
set -euo pipefail

echo "[dotline-turbo] Swapping Fedora kernel for kernel-cachyos-lto..."

FEDORA_VER="$(rpm -E %fedora)"
REPO_URL="https://copr.fedorainfracloud.org/coprs/bieszczaders/kernel-cachyos-lto/repo/fedora-${FEDORA_VER}/bieszczaders-kernel-cachyos-lto-fedora-${FEDORA_VER}.repo"

curl -fsSL "$REPO_URL" -o /etc/yum.repos.d/_copr-cachyos-lto.repo

# Remove stock Fedora kernel packages cleanly inside the container build
dnf5 -y --setopt=protected_packages= remove \
  kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra || true

# Clean up any leftover empty Fedora module directories
find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -exec rm -rf {} +

dnf5 -y install --setopt=install_weak_deps=False kernel-cachyos-lto

# Remove temporary COPR definition after build-time install
rm -f /etc/yum.repos.d/_copr-cachyos-lto.repo

# Locate installed CachyOS kernel version and verify vmlinuz exists
KVER="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort -V | tail -n1)"
if [[ -z "$KVER" || ! -f "/usr/lib/modules/${KVER}/vmlinuz" ]]; then
  echo "[dotline-turbo] ERROR: kernel-cachyos-lto vmlinuz missing under /usr/lib/modules/${KVER:-<none>}" >&2
  exit 1
fi

echo "[dotline-turbo] Building initramfs for $KVER (ostree/bootc compatible)..."
dracut --no-hostonly --kver "$KVER" --add ostree --reproducible --zstd -f "/usr/lib/modules/${KVER}/initramfs.img"
chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img"

# Clean build-time artifacts flagged by `bootc container lint`
rm -f /boot/symvers-*.zst
rm -rf /run/dnf /run/selinux-policy /run/unbound

echo "[dotline-turbo] Kernel swap complete ($KVER)."
