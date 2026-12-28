#!/usr/bin/env bash
# Dotline OS — Vault Profile Hardening (dotline-vault only)
# Enables strict sysctls and global GrapheneOS hardened_malloc via /etc/ld.so.preload.
# Do NOT run on dotline-core or dotline-turbo (breaks Wine/Proton & some games).
set -euo pipefail

echo "[dotline-vault] Applying strict security overrides..."

cat << 'EOF' > /usr/lib/sysctl.d/95-dotline-vault.conf
# Strict vault overrides (overrides 90-dotline.conf)
kernel.yama.ptrace_scope = 2
kernel.sysrq = 0
EOF

# Enable hardened_malloc globally only if the shared object is installed
HM_SO=""
for candidate in \
  /usr/lib64/libhardened_malloc.so \
  /usr/lib64/libhardened_malloc-light.so; do
  if [[ -f "$candidate" ]]; then
    HM_SO="$candidate"
    break
  fi
done

if [[ -n "$HM_SO" ]]; then
  echo "$HM_SO" > /etc/ld.so.preload
  echo "[dotline-vault] Enabled global allocator: $HM_SO"
else
  echo "[dotline-vault] WARNING: hardened_malloc .so not found; skipping /etc/ld.so.preload" >&2
fi

echo "[dotline-vault] Vault hardening complete."
