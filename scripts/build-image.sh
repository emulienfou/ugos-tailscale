#!/usr/bin/env bash
# Saves the official tailscale/tailscale image (linux/amd64, unmodified) as the
# app's single image tar. The tag must match rootfs_common/docker-compose.yaml.
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE=$(sed -nE 's#^ *image: (tailscale/tailscale:v[0-9.]+)$#\1#p' rootfs_common/docker-compose.yaml)
[ -n "$IMAGE" ] || { echo "no pinned tailscale/tailscale:vX.Y.Z image in compose" >&2; exit 1; }
OUT="rootfs_amd64/images/tailscale-${IMAGE##*:}.tar"
docker pull --platform linux/amd64 "$IMAGE"
mkdir -p "$(dirname "$OUT")"
rm -f rootfs_amd64/images/*.tar
docker save --platform linux/amd64 -o "$OUT" "$IMAGE"
echo "tags in $OUT:"; tar -xOf "$OUT" manifest.json | python3 -I -c 'import json,sys; print([t for m in json.load(sys.stdin) for t in m["RepoTags"]])'
