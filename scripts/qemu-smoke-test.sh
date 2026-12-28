#!/usr/bin/env bash
# Dotline OS — Local / CI QEMU+OVMF Boot Helper
# Boots a generated Dotline qcow2 disk or ISO with UEFI (and KVM if available)
# so you never ship visual, kernel, or boot changes blind.
set -euo pipefail

IMAGE="${1:-}"
RAM_MB="${DOTLINE_VM_RAM:-4096}"
CPUS="${DOTLINE_VM_CPUS:-4}"

if [[ -z "$IMAGE" || ! -f "$IMAGE" ]]; then
  printf 'Usage: %s <path-to-dotline.iso-or-.qcow2>\n' "$0" >&2
  exit 2
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  printf 'Error: qemu-system-x86_64 is not installed.\n' >&2
  exit 1
fi

ACCEL_ARGS=(-accel tcg)
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
  ACCEL_ARGS=(-enable-kvm -cpu host)
fi

OVMF_CODE=""
for candidate in \
  /usr/share/OVMF/OVMF_CODE_4M.fd \
  /usr/share/OVMF/OVMF_CODE.fd \
  /usr/share/edk2/ovmf/OVMF_CODE.fd; do
  if [[ -r "$candidate" ]]; then
    OVMF_CODE="$candidate"
    break
  fi
done

FIRMWARE_ARGS=()
if [[ -n "$OVMF_CODE" ]]; then
  FIRMWARE_ARGS=(-drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE}")
fi

DRIVE_ARGS=()
if [[ "$IMAGE" == *.iso ]]; then
  DRIVE_ARGS=(-cdrom "$IMAGE" -boot d)
else
  DRIVE_ARGS=(-drive "file=${IMAGE},if=virtio")
fi

exec qemu-system-x86_64 \
  "${ACCEL_ARGS[@]}" \
  "${FIRMWARE_ARGS[@]}" \
  -m "$RAM_MB" \
  -smp "$CPUS" \
  -vga virtio \
  -display default,show-cursor=on \
  "${DRIVE_ARGS[@]}"
