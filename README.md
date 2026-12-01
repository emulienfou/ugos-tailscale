# Tailscale for UGOS Pro

The official [Tailscale](https://tailscale.com) container, packaged as an App Center Docker app for UGREEN NAS devices running **UGOS Pro**. Use it for private remote access to the NAS, with no router ports to open.

> Unofficial community package. Not affiliated with or endorsed by Tailscale Inc. or UGREEN. "Tailscale" and the Tailscale logo are trademarks of Tailscale Inc.

![Overview](docs/screenshots/pc-01-overview-light.png)

## What it is

One container, the same setup as UGREEN's guide [How to Access Your UGREEN NAS Remotely](https://ai.ugreen.com/blogs/how-to/ugreen-nas-remote-access):

- the official, unmodified `tailscale/tailscale` image, pinned to a release tag (never `latest`)
- host network, `/dev/net/tun`, `NET_ADMIN` and `NET_RAW`, so every NAS service (UGOS on 9999/9443, SMB, other apps) answers on the NAS's Tailscale address
- configured entirely from the App Center settings; there is no web UI
- `--accept-dns=false`, so the NAS keeps its own DNS
- `TS_AUTH_ONCE=true`: the auth key is only used when the NAS isn't signed in yet
- `--no-logs-no-support`: no log uploads to Tailscale Inc.

## App settings

| Setting | Variable | |
|---|---|---|
| Tailscale auth key | `TS_AUTHKEY` | Required. From the admin console, **Settings › Keys** (`tskey-auth-…`) |
| Device name | `TS_HOSTNAME` | Optional, for example `ugreen-nas` |
| Subnet routes | `TS_ROUTES` | Optional, for example `192.168.1.0/24`. Approve them in the admin console |
| Extra tailscale up options | `TS_EXTRA_ARGS` | Optional, appended after `--accept-dns=false` |

Change them in App Center, then restart the app.

## Install

1. Download the latest `.upk` from [Releases](../../releases).
2. In UGOS Pro, open **App Center › Manual Install** and choose the file. The NAS must be authorized for developer packages.
3. Enter your auth key and start the app. The NAS appears under **Machines** in the [admin console](https://login.tailscale.com/admin/machines). Disable its key expiry there.
4. From a device running Tailscale, open `https://100.x.y.z:9443` (UGOS), `smb://100.x.y.z`, or use `100.x.y.z` in the UGREEN NAS app.

See the [help page](https://emulienfou.github.io/ugos-tailscale/help.html) for details and troubleshooting.

### Version numbers

UGOS rejects a middle version segment above 99, so Tailscale `1.Y.Z` is packed as app version `Y.Z.0`: Tailscale 1.104.7 is app version `104.7.0`. Each release names the exact Tailscale image.

## Build it yourself

Requirements: Docker, and UGREEN's [`ugcli`](https://developer.ugnas.com/en/doc/tools/ugcli.html). Don't commit `ugcli` or any signing file.

```bash
./scripts/build-image.sh   # pulls tailscale/tailscale:<tag> (amd64) and saves rootfs_amd64/images/*.tar
./scripts/pack.sh          # ugcli check + pack with the next build number (from BUILD)
```

`ugcli` warns about the host network, the capabilities and the device. Tailscale needs them to create its network interface. Commit `BUILD` after packing: UGOS only upgrades in place when the build number is higher.

[`extras/install-risk.yaml`](extras/install-risk.yaml) holds an installation notice in 11 languages. It covers the third-party service, the container's privileges and acceptance of the policies. ugcli 1.1.0.25 doesn't support `install_risk` yet; add the block back to `project.yaml` when packing with ugcli 1.1.0.31 or later.

### Automatic releases

[`.github/workflows/auto-release.yml`](.github/workflows/auto-release.yml) runs daily. When Tailscale publishes a newer stable release whose Docker Hub image exists, it moves the app to it (`scripts/upstream.sh apply`), saves the image, packs the next build, commits and publishes the `.upk` as a release. Run it manually with **force** to release packaging changes.

| Path | What it is |
|---|---|
| `project.yaml` | App Center metadata, links and install settings (11 languages) |
| `rootfs_common/docker-compose.yaml` | Compose file UGOS runs |
| `rootfs_common/icon.png` | App icon, rendered from `assets/icon.svg` by `scripts/render-icon.sh` |
| `scripts/` | Image save, packing, upstream tags, icon and screenshot rendering |
| `docs/` | GitHub Pages: overview, help, support, privacy policy, license; App Center screenshots |
| `extras/` | `install_risk` block for newer ugcli versions |

## Credits and licenses

- [Tailscale](https://github.com/tailscale/tailscale) is BSD-3-Clause, © Tailscale Inc & contributors, and is redistributed unmodified as the official image. The app icon uses the official Tailscale icon from that repository.
- This package (configuration, scripts and docs) is licensed under the [GNU GPL v3.0](LICENSE). Made by [emulienfou](https://davidsanchez.me).

See the [privacy policy](https://emulienfou.github.io/ugos-tailscale/privacy.html): the developer collects no data. Tailscale Inc. receives what it needs to connect your devices.
