#!/usr/bin/env bash
# Dotline OS — Strip KDE Plasma 6.8 background bloat for low RAM & zero idle churn.
# Avoids removing kf6-baloo shared libs (which breaks Dolphin/Plasma deps); instead
# masks runtime daemons and removes non-essential autostart entries safely.
set -euo pipefail

echo "[dotline] Stripping Plasma background daemons and autostart bloat..."

# Mask Baloo & Akonadi background indexers/servers globally for all users
for unit in kde-baloo.service akonadi.service; do
  systemctl --global mask "$unit" 2>/dev/null || true
done

# Disable noisy/unused desktop autostart entries without breaking core session
AUTOSTART_DIR="/etc/xdg/autostart"
mkdir -p "$AUTOSTART_DIR"
for desktop in \
  org.kde.discover.notifier.desktop \
  org.kde.kdeconnect.daemon.desktop \
  org.kde.kalendarac.desktop \
  org.kde.kmail2.desktop \
  geoclue-demo-agent.desktop; do
  if [[ -f "$AUTOSTART_DIR/$desktop" ]]; then
    if ! grep -q '^Hidden=' "$AUTOSTART_DIR/$desktop"; then
      printf '\nHidden=true\n' >> "$AUTOSTART_DIR/$desktop"
    fi
  elif [[ -f "/usr/share/autostart/$desktop" ]]; then
    printf '[Desktop Entry]\nHidden=true\n' > "$AUTOSTART_DIR/$desktop"
  fi
done

# Verify executable bit on Dotline CLI utilities
for bin in \
  /usr/bin/dotline-check-anticheat \
  /usr/bin/dotline-harden \
  /usr/bin/dotline-run \
  /usr/bin/dotline-game-mode \
  /usr/bin/dotline-dev \
  /usr/bin/dotline-ergonomics \
  /usr/bin/dotline-doctor \
  /usr/bin/dotline-ctl; do
  if [[ -f "$bin" ]]; then
    chmod 0755 "$bin"
  fi
done

# Rebuild font cache so Doto, Inter, and JetBrains Mono are available immediately
if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f /usr/share/fonts/doto || true
fi

# Activate /etc/chrony.d/10-dotline-nts.conf (Fedora's chrony.conf ignores /etc/chrony.d by default!)
if [[ -f /etc/chrony.conf ]]; then
  sed -i 's/^pool 2\.fedora\.pool\.ntp\.org/# &/' /etc/chrony.conf
  if ! grep -q '^confdir /etc/chrony\.d' /etc/chrony.conf; then
    printf '\n# Dotline OS NTS authenticated time drop-ins\nconfdir /etc/chrony.d\n' >> /etc/chrony.conf
  fi
fi

# Brand os-release cleanly while keeping ID=fedora and VERSION_ID=45 intact for compatibility
if [[ -f /usr/lib/os-release ]]; then
  sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="Dotline OS 45 (Fedora Kinoite Base)"/' /usr/lib/os-release
  if grep -q '^HOME_URL=' /usr/lib/os-release; then
    sed -i 's|^HOME_URL=.*|HOME_URL="https://github.com/Dev-Kartik-Codes/dotline-os"|' /usr/lib/os-release
  else
    printf 'HOME_URL="https://github.com/Dev-Kartik-Codes/dotline-os"\n' >> /usr/lib/os-release
  fi
fi

# Clean build-time runtime directory residue flagged by `bootc container lint`
# (/run/unbound is recreated cleanly at boot by /usr/lib/tmpfiles.d/unbound.conf)
rm -rf /run/dnf /run/selinux-policy /run/unbound

echo "[dotline] Plasma strip complete."
