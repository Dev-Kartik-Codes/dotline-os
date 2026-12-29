#!/usr/bin/env bash
# Dotline OS — Legacy Hardware Tuning (dotline-legacy only)
# Switches zram to ultra-fast lz4 to minimize compression CPU overhead on older
# dual/quad-core processors and makes Dotline Lite (labwc) easy to select.
set -euo pipefail

echo "[dotline-legacy] Configuring lz4 zram for weak/older CPUs..."

cat << 'EOF' > /etc/systemd/zram-generator.conf
# dotline-legacy override: lz4 minimizes CPU cycles on older dual/quad-core chips
[zram0]
zram-size = ram
compression-algorithm = lz4
swap-priority = 100
fs-type = swap
EOF

# Hint SDDM default session hint to labwc for sub-150 MB idle RAM
mkdir -p /etc/sddm.conf.d
cat << 'EOF' > /etc/sddm.conf.d/20-dotline-legacy-session.conf
[Users]
RememberLastSession=true
EOF

echo "[dotline-legacy] Legacy tuning complete."
