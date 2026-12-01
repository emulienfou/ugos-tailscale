#!/usr/bin/env bash
# Upstream tailscale/tailscale tag handling.
#   scripts/upstream.sh current         tag in rootfs_common/docker-compose.yaml (e.g. v1.104.7)
#   scripts/upstream.sh latest          newest stable vX.Y.Z GitHub release whose Docker Hub image exists
#   scripts/upstream.sh newer <a> <b>   exit 0 if tag a is newer than tag b
#   scripts/upstream.sh appversion <t>  UGOS app version for a tag: v1.Y.Z -> Y.Z.0
#   scripts/upstream.sh apply <tag>     point the compose file and project.yaml at <tag>
# Never uses "latest": only explicit, fully versioned tags.
# UGOS rejects a middle version segment above 99, so Tailscale 1.Y.Z is packed
# as app version Y.Z.0. A Tailscale 2.x needs a human decision: apply refuses it.
set -euo pipefail
cd "$(dirname "$0")/.."
TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+$'
COMPOSE=rootfs_common/docker-compose.yaml

current() { sed -nE 's#^ *image: tailscale/tailscale:(v[0-9.]+)$#\1#p' "$COMPOSE" | head -1; }

hub_has() { # tag
  curl -fsS --retry 3 -o /dev/null "https://hub.docker.com/v2/repositories/tailscale/tailscale/tags/$1"
}

latest() {
  local t
  for t in $(curl -fsSL --retry 3 ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
      'https://api.github.com/repos/tailscale/tailscale/releases?per_page=30' |
    python3 -I -c '
import json, re, sys
tags = [r["tag_name"] for r in json.load(sys.stdin) if not r["draft"] and not r["prerelease"]]
tags = [t for t in tags if re.match(r"'"$TAG_RE"'", t)]
key = lambda t: [int(x) for x in re.findall(r"\d+", t)]
print("\n".join(sorted(tags, key=key, reverse=True)))'); do
    # Releases can appear before the image is pushed: take the newest that exists.
    if hub_has "$t"; then echo "$t"; return; fi
    echo "skipping $t: not on Docker Hub yet" >&2
  done
}

newer() {
  python3 -I -c '
import re, sys
k = lambda t: [int(x) for x in re.findall(r"\d+", t)]
sys.exit(0 if k(sys.argv[1]) > k(sys.argv[2]) else 1)' "$1" "$2"
}

appversion() {
  local t=$1 maj min pat
  [[ $t =~ $TAG_RE ]] || { echo "bad tag: $t" >&2; exit 1; }
  IFS=. read -r maj min pat <<<"${t#v}"
  [[ $maj == 1 ]] || { echo "Tailscale $t: major version $maj needs a new app version scheme" >&2; exit 1; }
  echo "$min.$pat.0"
}

apply() {
  local tag=$1 ver
  ver=$(appversion "$tag")
  sed -i.bak -E "s#^( *image: tailscale/tailscale:)v[0-9.]+\$#\1$tag#" "$COMPOSE"
  sed -i.bak -E "s#^version: .*#version: $ver#" project.yaml
  rm -f "$COMPOSE.bak" project.yaml.bak
  grep -q "image: tailscale/tailscale:$tag\$" "$COMPOSE"
  grep -q "^version: $ver\$" project.yaml
  echo "now on tailscale/tailscale:$tag (app version $ver)"
}

case ${1:-} in
  current) current ;;
  latest) latest ;;
  newer) newer "$2" "$3" ;;
  appversion) appversion "$2" ;;
  apply) apply "$2" ;;
  *) echo "usage: $0 current|latest|newer <a> <b>|appversion <tag>|apply <tag>" >&2; exit 2 ;;
esac
