<div align="center">
  <br>
  <a href="#one-command-install">
    <img src="https://img.shields.io/badge/MAC_MEDIA_STACK-00C853?style=for-the-badge&logo=apple&logoColor=white" alt="Mac Media Stack" height="40" />
  </a>
  <br><br>
  <strong>Self-hosted media server for macOS</strong>
  <br>
  <sub>Automatically find, download, and organize movies and TV shows.<br>Browse a Netflix-like interface, click what you want, and it handles the rest.</sub>
  <br><br>
  <img src="https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white" />
  <img src="https://img.shields.io/badge/OrbStack-000000?style=flat-square&logo=data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjQiIGhlaWdodD0iMjQiIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0ibm9uZSIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48Y2lyY2xlIGN4PSIxMiIgY3k9IjEyIiByPSIxMCIgZmlsbD0id2hpdGUiLz48L3N2Zz4=&logoColor=white" />
  <img src="https://img.shields.io/badge/Plex-EBAF00?style=flat-square&logo=plex&logoColor=white" />
  <img src="https://img.shields.io/badge/Jellyfin-00A4DC?style=flat-square&logo=jellyfin&logoColor=white" />
  <img src="https://img.shields.io/badge/Sonarr-00CCFF?style=flat-square&logo=sonarr&logoColor=white" />
  <img src="https://img.shields.io/badge/Radarr-FFC230?style=flat-square&logo=radarr&logoColor=black" />
  <img src="https://img.shields.io/badge/qBittorrent-2F67BA?style=flat-square&logo=qbittorrent&logoColor=white" />
  <img src="https://img.shields.io/badge/macOS-000000?style=flat-square&logo=apple&logoColor=white" />
  <br><br>
  <img src="https://img.shields.io/github/stars/liamvibecodes/mac-media-stack?style=flat-square&color=yellow" />
  <img src="https://img.shields.io/github/license/liamvibecodes/mac-media-stack?style=flat-square" />
  <br><br>
</div>

## Why This One?

There are dozens of *arr stack Docker Compose repos on GitHub. Almost all of them dump a compose file and leave you to figure out the rest. This one is different:

- **One command to install.** Clone, configure, and start everything with a single `curl | bash`. No 45-minute manual setup.
- **Auto-configures itself.** The configure script wires up Radarr, Sonarr, Prowlarr, Seerr, and qBittorrent via their APIs. No clicking through 6 different web UIs.
- **Built for macOS.** Native paths, launchd instead of systemd, OrbStack or Docker Desktop instead of bare Docker. Not a Linux guide with "should work on Mac" in the footnotes.
- **Self-healing.** Hourly health checks restart anything that goes down. VPN drops, container crashes, stalled downloads — handled automatically.

---

## What's Included

| Service | What It Does |
|---------|-------------|
| **Seerr** | Netflix-style UI for browsing and requesting movies/shows |
| **Plex** | Plays your media on any device (TV, phone, laptop) |
| **Jellyfin** | Open-source alternative to Plex (opt-in via `--jellyfin` flag) |
| **Radarr** | Automatically finds and downloads movies |
| **Sonarr** | Automatically finds and downloads TV shows |
| **Prowlarr** | Manages search indexers for Radarr/Sonarr |
| **qBittorrent** | Downloads torrents through a VPN tunnel |
| **Gluetun** | VPN container (ProtonVPN or PIA) so downloads are private |
| **Bazarr** | Auto-fetches subtitles |
| **FlareSolverr** | Bypasses Cloudflare protection on certain indexers |
| **Watchtower** | Optional auto-updater (opt-in profile) |

## Requirements

- macOS (any recent version)
- [OrbStack](https://orbstack.dev) (recommended) or [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- A Plex account (free) or Jellyfin (no account needed)
- VPN credentials (ProtonVPN or PIA)

> **Why OrbStack?** It starts in ~2 seconds (vs 30s for Docker Desktop), uses ~1GB RAM (vs 4GB), and has 2-10x faster file I/O. It's a drop-in replacement that runs the same Docker commands. Docker Desktop works fine too.

## One-Command Install

Requires OrbStack (or Docker Desktop) and Plex already installed. Handles everything else.

```bash
curl -fsSL https://raw.githubusercontent.com/liamvibecodes/mac-media-stack/main/bootstrap.sh | bash
```

Pass flags to the one-command installer:

```bash
curl -fsSL https://raw.githubusercontent.com/liamvibecodes/mac-media-stack/main/bootstrap.sh | bash -s -- --jellyfin
curl -fsSL https://raw.githubusercontent.com/liamvibecodes/mac-media-stack/main/bootstrap.sh | bash -s -- --pia
```

Optional flags when running from a local clone:

```bash
bash bootstrap.sh --media-dir /Volumes/T9/Media --config-dir ~/home-media-stack/config --install-dir ~/mac-media-stack --non-interactive
bash bootstrap.sh --jellyfin  # use Jellyfin instead of Plex
bash bootstrap.sh --pia       # use PIA instead of ProtonVPN
```

## Update Existing Clone

Already cloned an older version and want the latest release tag without reinstalling?

One-liner (run inside your existing clone directory):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/liamvibecodes/mac-media-stack/main/scripts/update-to-latest-release.sh)
```

Local script (once present):

```bash
bash scripts/update-to-latest-release.sh
```

Use this when you want **repo code updates** (scripts/docs/compose defaults) from upstream release tags.

## Image-Only Update (Safe/Manual)

Want to refresh only container images while keeping your local branch/custom commits intact?

```bash
bash scripts/update-images.sh
```

Optional:

```bash
bash scripts/update-images.sh --services all
bash scripts/update-images.sh --services qbittorrent,sonarr,radarr
bash scripts/update-images.sh --yes
```

What it does:
- Refreshes pinned digests for selected services (`running` by default)
- Shows digest changes and available source/changelog links before applying
- Asks for approval (`Approve image update? [y/N]`)
- Deploys and runs `scripts/health-check.sh`
- Auto-rolls back to previous digests if deploy/health-check fails
- Auto-commits `docker-compose.yml` and `IMAGE_LOCK.md` on success

Use this when you want **image updates only** without changing your branch to upstream release tags.

<details>
<summary>See it in action</summary>
<br>
<img src="demo.gif" alt="Mac Media Stack install demo" width="700" />
</details>

### Choosing Your Media Server

**Plex** (default) runs natively on macOS. Polished apps, easy remote streaming, free Plex account required.

**Jellyfin** is fully open source with no account needed. Add `--jellyfin` to the bootstrap command or set `MEDIA_SERVER=jellyfin` in `.env`. It runs as a Docker container alongside everything else.

### Choosing Your VPN Provider

**ProtonVPN** is the default and uses WireGuard credentials.

**PIA** uses OpenVPN credentials. Add `--pia` to bootstrap to auto-configure all VPN settings in `.env`.

`VPN_PORT_FORWARDING_PROVIDER` controls which provider-specific forwarding code is used. Leave it empty to use the current VPN provider automatically. If you set it explicitly for PIA, use exactly `private internet access`. Do not use `pia` for this field.

### Path Layout (Recommended)

- Keep media content on your media drive/share with `MEDIA_DIR` (for `Movies`, `TV Shows`, `Downloads`).
- Keep app databases/configs on local disk with `CONFIG_DIR` (for Radarr/Sonarr/qBittorrent/Seerr/etc).
- Default local config path is `~/home-media-stack/config`.

Example:

```env
MEDIA_DIR=/Volumes/media
MEDIA_SHARE_URL=smb://YOURUSERNAME@nas.local/media
CONFIG_DIR=/Users/YOURUSERNAME/home-media-stack/config
```

Using SMB/NFS for `CONFIG_DIR` can cause SQLite `database is locked` errors.

If `MEDIA_DIR` lives under `/Volumes/...`, set `MEDIA_SHARE_URL` to the SMB share URL and keep the password in macOS Keychain. The auto-healer can then attempt the mount on login/reboot before it resumes the paused services. `restart: unless-stopped` is not enough on its own on macOS because Docker can start before the media volume is available.

## Manual Quick Start

If you prefer to run each step yourself:

```bash
git clone https://github.com/liamvibecodes/mac-media-stack.git
cd mac-media-stack
bash scripts/setup.sh        # creates folders, generates .env (ProtonVPN defaults)
# or: bash scripts/setup.sh --pia
# or with explicit paths:
# bash scripts/setup.sh --media-dir /Volumes/media --config-dir ~/home-media-stack/config
# edit .env and add your VPN credentials
bash scripts/doctor.sh       # preflight validation before first boot
docker compose up -d         # start everything
# if MEDIA_SERVER=jellyfin in .env:
docker compose --profile jellyfin up -d
docker compose --profile autoupdate up -d watchtower  # optional auto-updates
bash scripts/configure.sh     # auto-configure all services + Radarr/Sonarr/Prowlarr auth defaults
```

`scripts/configure.sh` also ensures Arr download category folders exist (`/downloads/complete/radarr` and `/downloads/complete/tv-sonarr`) and applies Prowlarr indexer payloads with valid priorities for current API validation.

If the media mount is missing after a reboot, mount-dependent services (`qbittorrent`, `sonarr`, `radarr`, `bazarr`, and `jellyfin` when enabled) stay paused instead of repeatedly failing against `/Volumes/...`. `gluetun`, `prowlarr`, `seerr`, and `flaresolverr` can still recover independently. When `MEDIA_SHARE_URL` is set, the auto-healer remounts the share itself with `mount volume` and the password saved in your login Keychain (connect once from Finder with "Remember this password"). It first checks that the server answers on the SMB port, waiting up to `MEDIA_HOST_WAIT_SECONDS` (default 240) for it to come back after something like a router reboot. Mount attempts are skipped while the server is unreachable. Attempts that reach the server but fail back off from `MOUNT_RETRY_MIN_SECONDS` (default 300) up to `MOUNT_RETRY_INTERVAL_SECONDS` (default 3600), so repeated failures cannot pile up macOS password dialogs. If the share is still listed but stops responding, the healer waits for the server and lets the macOS SMB client reconnect; if it stays hung, it raises an alert instead of unmounting, because background jobs cannot unmount network volumes reliably. If an empty `/Volumes/<share>` folder was left behind, it mounts onto that folder rather than letting macOS pick `/Volumes/<share>-1`. Set any of these variables in the launchd environment to change them. Once the mount returns, the auto-healer resumes the paused services automatically. To make recovery after router reboots reliable, give the NAS a DHCP reservation on your router so its address never changes.

Manual recovery after the mount returns:

```bash
bash scripts/mount-media-share.sh
bash scripts/doctor.sh --media-dir /Volumes/media --config-dir ~/home-media-stack/config
docker compose up -d qbittorrent sonarr radarr bazarr
# if MEDIA_SERVER=jellyfin in .env:
docker compose --profile jellyfin up -d jellyfin
bash scripts/health-check.sh
```

## Full Setup Guide

See [SETUP.md](SETUP.md) for the complete step-by-step walkthrough.
Pinned digest matrix: [IMAGE_LOCK.md](IMAGE_LOCK.md)

By default, service web UIs are bound to `127.0.0.1` for safer local-only access. To intentionally expose selected services on LAN/Tailnet, set the corresponding `*_BIND_IP=0.0.0.0` values in `.env` (for example `SEERR_BIND_IP`, `SONARR_BIND_IP`, `RADARR_BIND_IP`, `PROWLARR_BIND_IP`, `BAZARR_BIND_IP`, `QBITTORRENT_BIND_IP`, `FLARESOLVERR_BIND_IP`).

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/setup.sh` | Creates folder structure, migrates legacy config to local disk, and generates `.env` |
| `scripts/doctor.sh` | Runs preflight checks (runtime, env, compose, ports, and external media mount readiness) |
| `scripts/configure.sh` | Auto-configures service connections (including Radarr/Sonarr/Prowlarr auth defaults) |
| `scripts/health-check.sh` | Checks if everything is running correctly and reports paused services when `MEDIA_DIR` is unavailable |
| `scripts/auto-heal.sh` | Self-healer (runs every 5 min; repairs VPN/container/mount drift, pauses mount-dependent services, and alerts after 15 minutes of downtime) |
| `scripts/install-auto-heal.sh` | Installs auto-heal as a background job via launchd, with mount watch paths for faster resume |
| `scripts/mount-media-share.sh` | Manually mount `MEDIA_SHARE_URL` and wait for `MEDIA_DIR` to become ready |
| `scripts/update-to-latest-release.sh` | Updates an older clone to the latest tagged release safely |
| `scripts/update-images.sh` | Safe image-only updater with approval gate, health-check, rollback, and auto-commit |
| `scripts/refresh-image-lock.sh` | Low-level digest refresher (used by `scripts/update-images.sh`) |

When changing web UI exposure, prefer editing `.env` bind variables (for example `SONARR_BIND_IP=0.0.0.0`) and then redeploying with `docker compose up -d` followed by `bash scripts/health-check.sh`.

Local path/runbook reference is generated at `~/home-media-stack/README.md` each time `scripts/setup.sh` runs.

Auto-heal logs go to `~/Library/Logs/media-stack/auto-heal.log`. Launchd stdout/stderr logs live under `~/Library/Logs/media-stack/launchd/`. If mount-dependent services stay down for 15 minutes, auto-heal sends a local macOS notification and sends a recovery notification once the stack is healthy again.

## What It Looks Like

<img src="ui-flow.gif" alt="Request to streaming UI flow" width="700" />

## Day-to-Day Usage

| What | Where |
|------|-------|
| Browse and request movies/shows | http://localhost:5055 |
| Watch your media (Plex) | http://localhost:32400/web |
| Watch your media (Jellyfin) | http://localhost:8096 |

Everything else is automatic. Requests get searched, downloaded, imported, and subtitled without any manual steps.

## How It Works

<img src="flow.gif" alt="Request to streaming flow" width="700" />

```
You (Seerr) -> Radarr/Sonarr -> Prowlarr (search) -> qBittorrent (download via VPN) -> Plex (watch)
                                                        Bazarr (subtitles) ^
```

All services run as Docker containers. Plex runs natively on macOS (or Jellyfin runs in Docker if selected). Download traffic routes through your VPN provider (ProtonVPN or PIA). Everything else uses your normal internet connection.

## Looking for More?

Check out [mac-media-stack-advanced](https://github.com/liamvibecodes/mac-media-stack-advanced) for the full power-user setup with transcoding (Tdarr), TRaSH quality profiles (Recyclarr), Plex metadata automation (Kometa), download watchdog, VPN failover, automated backups, and optional music management (Lidarr + Tidarr for Hi-Res FLAC from Tidal).
Already running basic and want to migrate? Follow the upgrade guide: [mac-media-stack-advanced/UPGRADE.md](https://github.com/liamvibecodes/mac-media-stack-advanced/blob/main/UPGRADE.md).

## Companion Tools

| Tool | What It Does |
|------|-------------|
| [mac-media-stack-permissions](https://github.com/liamvibecodes/mac-media-stack-permissions) | Audit and fix file permissions across your stack |
| [mac-media-stack-backup](https://github.com/liamvibecodes/mac-media-stack-backup) | Automated backup and restore for configs and databases |

## Author

Built by [@liamvibecodes](https://github.com/liamvibecodes)

## License

[MIT](LICENSE)
