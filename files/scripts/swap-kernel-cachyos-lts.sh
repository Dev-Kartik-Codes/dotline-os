#!/usr/bin/env bash
# Dotline OS — Legacy x86-64-v2 LTS Kernel Swap (dotline-legacy only)
# Replaces Fedora's stock kernel with kernel-cachyos-lts (6.18 LTS, x86-64-v2 safe).
# Avoids SIGILL/boot failures on pre-Haswell / decade-old CPUs lacking AVX2.
set -euo pipefail

echo "[dotline-legacy] Swapping Fedora kernel for kernel-cachyos-lts (x86-64-v2 compatible)..."

FEDORA_VER="$(rpm -E %fedora)"
REPO_URL="https://copr.fedorainfracloud.org/coprs/bieszczaders/kernel-cachyos/repo/fedora-${FEDORA_VER}/bieszczaders-kernel-cachyos-fedora-${FEDORA_VER}.repo"

curl -fsSL "$REPO_URL" -o /etc/yum.repos.d/_copr-cachyos.repo

dnf5 -y --setopt=protected_packages= remove \
  kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra || true

find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -exec rm -rf {} +

dnf5 -y install --setopt=install_weak_deps=False kernel-cachyos-lts

rm -f /etc/yum.repos.d/_copr-cachyos.repo

KVER="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort -V | tail -n1)"
if [[ -z "$KVER" || ! -f "/usr/lib/modules/${KVER}/vmlinuz" ]]; then
  echo "[dotline-legacy] ERROR: kernel-cachyos-lts vmlinuz missing under /usr/lib/modules/${KVER:-<none>}" >&2
  exit 1
fi

echo "[dotline-legacy] Building initramfs for $KVER (ostree/bootc compatible)..."
dracut --no-hostonly --kver "$KVER" --add ostree --reproducible --zstd -f "/usr/lib/modules/${KVER}/initramfs.img"
chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img"

# Clean build-time artifacts flagged by `bootc container lint`
rm -f /boot/symvers-*.zst
rm -rf /run/dnf /run/selinux-policy /run/unbound

echo "[dotline-legacy] LTS kernel swap complete ($KVER)."
