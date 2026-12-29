#!/usr/bin/env bash
# Dotline OS — Interactive Netinstall ISO Builder (Fedora 45 Everything + bootc Kickstart)
# Produces a single ~1.2 GiB bootable .iso (under GitHub Releases' 2 GiB cap) that boots
# Fedora 45 Anaconda and installs the chosen Dotline OS :45 OCI image directly from GHCR.
#
# Usage: ./scripts/build-netinst-iso.sh [profile] [output-dir]
#   profile: dotline-core | dotline-core-nvidia | dotline-turbo | dotline-legacy | dotline-vault
set -euo pipefail

PROFILE="${1:-dotline-core}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="${2:-$REPO_ROOT/build-output}"
WORK_DIR="$OUT_DIR/work-${PROFILE}"

case "$PROFILE" in
  dotline-core|dotline-core-nvidia|dotline-turbo|dotline-legacy|dotline-vault) ;;
  *)
    printf 'Usage: %s [dotline-core|dotline-core-nvidia|dotline-turbo|dotline-legacy|dotline-vault] [output-dir]\n' "$0" >&2
    exit 2
    ;;
esac

# Official Fedora 45 Everything netinst ISO (1,261,156,352 bytes, PGP-signed CHECKSUM)
FEDORA_ISO_NAME="Fedora-Everything-netinst-x86_64-45-1.4.iso"
FEDORA_ISO_URL="https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/iso/${FEDORA_ISO_NAME}"
FEDORA_ISO_SHA256="42abc36792f91575b2f541db19110cc661864819031e57cd5f5c9ec764ebbddf"

BASE_ISO="${DOTLINE_BASE_ISO:-$OUT_DIR/$FEDORA_ISO_NAME}"
KS_TEMPLATE="$REPO_ROOT/iso/dotline-netinst.ks.in"
KS_FILE="$WORK_DIR/${PROFILE}.ks"
FINAL_ISO="$OUT_DIR/${PROFILE}-45-netinst.iso"

mkdir -p "$OUT_DIR" "$WORK_DIR"

if [[ ! -f "$KS_TEMPLATE" ]]; then
  printf 'Error: missing Kickstart template: %s\n' "$KS_TEMPLATE" >&2
  exit 1
fi

for cmd in curl sha256sum ksvalidator mkksiso; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    printf 'Error: required tool not found: %s (install lorax pykickstart curl coreutils on Fedora 45)\n' "$cmd" >&2
    exit 1
  fi
done

# Render & validate Kickstart against Fedora 45 schema
sed "s/@PROFILE@/${PROFILE}/g" "$KS_TEMPLATE" > "$KS_FILE"
printf '[dotline-iso] Validating Kickstart for %s (F45)...\n' "$PROFILE"
ksvalidator -v F45 "$KS_FILE"

# Download & verify official Fedora 45 netinst ISO once
if [[ ! -f "$BASE_ISO" ]]; then
  printf '[dotline-iso] Downloading %s...\n' "$FEDORA_ISO_NAME"
  curl -fL --retry 3 --retry-delay 5 -o "${BASE_ISO}.part" "$FEDORA_ISO_URL"
  mv "${BASE_ISO}.part" "$BASE_ISO"
fi

printf '[dotline-iso] Verifying SHA-256 of %s...\n' "$BASE_ISO"
printf '%s  %s\n' "$FEDORA_ISO_SHA256" "$BASE_ISO" | sha256sum -c -

# ISO-9660 volume label (<= 32 chars, uppercase alphanumeric + hyphen)
VOLID="DOTLINE-45"
if [[ "$PROFILE" != "dotline-core" ]]; then
  SUFFIX="${PROFILE#dotline-}"
  VOLID="DOTLINE-${SUFFIX^^}-45"
fi

rm -f "$FINAL_ISO" "${FINAL_ISO}.sha256"
printf '[dotline-iso] Building %s (volid=%s)...\n' "$FINAL_ISO" "$VOLID"
mkksiso \
  --ks "$KS_FILE" \
  -V "$VOLID" \
  -R "Install Fedora 45" "Install Dotline OS 45 (${PROFILE})" \
  --tmp "$WORK_DIR" \
  "$BASE_ISO" \
  "$FINAL_ISO"

chmod 0644 "$FINAL_ISO"
(
  cd "$OUT_DIR"
  sha256sum "$(basename -- "$FINAL_ISO")" > "$(basename -- "$FINAL_ISO").sha256"
)
rm -rf "$WORK_DIR"

printf '[dotline-iso] Done: %s\n' "$FINAL_ISO"
ls -lh "$FINAL_ISO" "${FINAL_ISO}.sha256"
