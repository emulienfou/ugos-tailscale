#!/usr/bin/env bash
# Renders assets/icon.svg (official Tailscale icon on a UGOS tile) to rootfs_common/icon.png, 256x256.
set -euo pipefail
cd "$(dirname "$0")/.."
docker run --rm -v "$PWD":/w alpine:3.22 sh -c 'apk add -q --no-cache rsvg-convert >/dev/null 2>&1 || apk add -q --no-cache librsvg >/dev/null; rsvg-convert -w 256 -h 256 -o /w/rootfs_common/icon.png /w/assets/icon.svg'
python3 -I -c 'import struct,sys; d=open(sys.argv[1],"rb").read(); w,h=struct.unpack(">II",d[16:24]); print(f"icon {w}x{h}, {len(d)} bytes"); assert (w,h)==(256,256) and len(d)<100*1024' rootfs_common/icon.png
