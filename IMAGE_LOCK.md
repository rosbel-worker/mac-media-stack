# Image Lock Matrix

This stack is pinned to exact image digests in `docker-compose.yml` for reproducible installs.

Tested lock snapshot:
- Date: `2026-06-24`
- Docker Engine: `29.4.0`
- Platform: `aarch64 (OrbStack)`

| Service | Locked Image |
|---|---|
| flaresolverr | `ghcr.io/flaresolverr/flaresolverr@sha256:139dfee1c6f89249c8d665d1333a42e8ec74ec0a86bc6bb1c8461e10d3a66a47` |
| gluetun | `qmcgaw/gluetun@sha256:0e999c910d8077458ffbd869acfd9faa2a49decbca02afec6370277854587b3e` |
| qbittorrent | `lscr.io/linuxserver/qbittorrent@sha256:abbf2aeeb58b641977a012d0ab69939eb277cb827078450b142f782b1cd6893c` |
| radarr | `lscr.io/linuxserver/radarr@sha256:1e95b5c13fe015361a9ae1c4d99fc2336816790aaea60fa74b2ffebe076a69e0` |
| seerr | `ghcr.io/seerr-team/seerr@sha256:c92d2dc117f62185e7bcb88cd56efd374ea79210eaf433275449e8d5988eb5a8` |
| sonarr | `lscr.io/linuxserver/sonarr@sha256:02bc962946fef994e67a38152446df25c10a52f8583aefeeb6467f9dd44cab99` |
| prowlarr | `lscr.io/linuxserver/prowlarr@sha256:7ab5769616c1929247c8e7944453253f0b777fac2724c3bc9976ae2ff4023257` |
| watchtower (optional) | `containrrr/watchtower@sha256:6dd50763bbd632a83cb154d5451700530d1e44200b268a4e9488fefdfcf2b038` |
| bazarr | `lscr.io/linuxserver/bazarr@sha256:aaaa087af75a73b7ac765dcc5d748874cfafdb93c23ec9f64fbb481dea291b23` |

## Updating The Lock

Run:
```bash
bash scripts/refresh-image-lock.sh --services all
```

Then smoke test the stack and commit the updated lock files.
