#!/usr/bin/env bash
# Dotline OS — Reproducible bootc-image-builder ISO / QCOW2 Builder
# Works with either podman or docker. Remember: GitHub Releases caps single assets at 2 GiB,
# so host large ISOs externally with SHA-256 + cosign verification.
set -euo pipefail

IMAGE="${1:-ghcr.io/dev-kartik-codes/dotline-core:45}"
TYPE="${2:-qcow2}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$REPO_ROOT/build-output"
BIB_IMAGE="quay.io/centos-bootc/bootc-image-builder:latest"

case "$TYPE" in
  iso|qcow2|raw|anaconda-iso) ;;
  *)
    printf 'Usage: %s [oci-image-ref] [qcow2|raw|iso|anaconda-iso]\n' "$0" >&2
    exit 2
    ;;
esac

ENGINE=""
if command -v podman >/dev/null 2>&1; then
  ENGINE="podman"
elif command -v docker >/dev/null 2>&1; then
  ENGINE="docker"
else
  printf 'Error: podman or docker is required.\n' >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
printf '[dotline] Building %s from %s using %s...\n' "$TYPE" "$IMAGE" "$ENGINE"

ENGINE_ARGS=()
BIB_ARGS=(--type "$TYPE" --config /config.toml)
if [[ "$ENGINE" == "podman" ]]; then
  ENGINE_ARGS+=(-v /var/lib/containers/storage:/var/lib/containers/storage)
  if podman image exists "$IMAGE" 2>/dev/null; then
    BIB_ARGS+=(--local)
  fi
else
  if [[ -d /var/lib/containers/storage ]]; then
    ENGINE_ARGS+=(-v /var/lib/containers/storage:/var/lib/containers/storage)
  elif docker image inspect "$IMAGE" >/dev/null 2>&1 && [[ "$IMAGE" != */* ]]; then
    printf 'Error: bootc-image-builder reads Podman containers-storage or a remote OCI registry.\n' >&2
    printf 'Push %s to a registry or install podman (and load via podman load) before running %s.\n' "$IMAGE" "$0" >&2
    exit 1
  fi
fi

"$ENGINE" run --rm --privileged \
  --pull=newer \
  -v "$OUT_DIR:/output" \
  -v "$REPO_ROOT/iso/dotline-disk.toml:/config.toml:ro" \
  "${ENGINE_ARGS[@]}" \
  "$BIB_IMAGE" \
  "${BIB_ARGS[@]}" \
  "$IMAGE"

printf '[dotline] Artifacts written to %s\n' "$OUT_DIR"
find "$OUT_DIR" -maxdepth 1 -type f ! -name SHA256SUMS -exec sha256sum {} + > "$OUT_DIR/SHA256SUMS" 2>/dev/null || true
