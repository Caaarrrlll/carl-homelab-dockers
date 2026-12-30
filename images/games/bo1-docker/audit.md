# Audit Log — Call of Duty: Black Ops servers (Plutonium T5)

## Image

| Item | Value |
|---|---|
| Source repo | `Caaarrrlll/carl-homelab-dockers` |
| Docker Hub images | `caaarrrlll/bo1-mp:latest` (target `multiplayer`), `caaarrrlll/bo1-zombies:latest` (target `zombies`) |
| Base image | `caaarrrlll/wine-baseimage:latest` |
| Build context | `images/games/bo1-docker/` |
| Last audited | 2026-12-30 |

## Current snapshot

- **Built, not tested on Unraid yet.** First CI build 2026-12-30: run
  52698022208 green, both images.
- One Dockerfile; the two targets differ only in `GAME_MODE`, `CONFIG_FILE`,
  `PORT` and `MAX_CLIENTS`.
- Installs `libfreetype6` and `libgnutls30t64` (amd64 + i386) and `xvfb`. WineHQ
  only recommends the two libraries, so they are named here instead of relying
  on another package to bring them in (the build log shows i386 GnuTLS was
  already in the base image).
- `plutonium-updater` 0.4.5, SHA-256 pinned (calculated here; the project
  publishes no checksums). It updates `/data/plutonium` on every start.
- `start.sh` (root) applies `UID`/`GID`/`UMASK` and the ownership of `/data`,
  then becomes `start-server.sh` as that user with `setpriv`.
- `start-server.sh` checks settings and game files, seeds the default config,
  starts Xvfb, prepares the prefix `/data/wine` and runs
  `plutonium-bootstrapper-win32.exe`. A wrong setting = log and sleep; server
  exit = container exit.
- `/gamefiles` is never changed by the scripts.
- Launch arguments follow the start scripts of `xerxes-at/T5ServerConfig`
  (linked from Plutonium's own guide). The configs in `config/` are our own.

## Change log

| Date | Commit | Change | Notes |
|---|---|---|---|
| 2026-12-30 | `4f88ed4` | First version | ROADMAP 27. DLC maps listed as comments in both default configs. `bash -n`, stubbed runs of `start-server.sh`, and a green CI build. |

## Known issues / follow-ups

- Unconfirmed until the first test: Plutonium runs under the current WineHQ
  stable with this package set; `g_password` works for zombies.
- **Accepted:** the server key and passwords are on the server's command line
  (visible with `ps` inside the container). Plutonium takes the key that way.
- A Plutonium change can break the image at any time, because Plutonium is
  always updated to the newest version.

## Audit checklist

- [ ] Base image tag still exists and both targets build.
- [ ] `plutonium-updater` version and SHA-256 are current.
- [ ] Both servers start, appear in the server browser and can be joined.
- [ ] README, templates and Dockerfile defaults agree.
- [ ] No secrets or credentials added.
