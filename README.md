# carl-homelab-dockers

Monorepo for my homelab's Docker images and **Unraid** templates. Its main
focus is **game servers**: the image chain that runs an **ARK: Survival
Ascended** dedicated server cluster under Wine. A smaller second area holds
**templates for self-hosted apps** such as Fluxer (a Discord alternative),
Caddy and Note Taker: services that only need an Unraid wrapper around an
upstream image get a template in `templates/` rather than an image here.
(The former `fluxer-aio` image was retired on 2026-12-13, when Fluxer began
shipping its own single-container image.)

Related project: the chat bot for Discord and Fluxer lives in its own repo,
[Caaarrrlll/botsu](https://github.com/Caaarrrlll/botsu) (own CI, image and
Unraid template).

**Running, updating or rolling back these images?** Follow
[`docs/operations.md`](docs/operations.md): plain step-by-step procedures for
setup, updates, manual rebuilds and rollback, usable by anyone (or any
assistant) without knowing this repository's history.

(Formerly `carl-gaming-dockers`, renamed 2026-11-18; the old GitHub URL
redirects.)

## Images

| Path | Docker Hub image | Base |
|---|---|---|
| `images/systems/debian-base` | `caaarrrlll/debian-slim-baseimage:trixie-latest` | `debian:trixie-slim` |
| `images/systems/fedora-base` | `caaarrrlll/fedora-baseimage:latest` | `fedora:44` |
| `images/systems/wine-base` | `caaarrrlll/wine-baseimage:latest` | `caaarrrlll/debian-slim-baseimage:trixie-latest` |
| `images/games/asa-docker` | `caaarrrlll/asa-wine:latest` | `caaarrrlll/wine-baseimage:latest` |
| `images/games/bo1-docker` | `caaarrrlll/bo1-mp:latest`, `caaarrrlll/bo1-zombies:latest` | `caaarrrlll/wine-baseimage:latest` |

## Dependency chain

```
debian:trixie-slim
  └─ debian-slim-baseimage
       └─ wine-baseimage
            ├─ asa-wine (ARK: Survival Ascended)
            ├─ bo1-mp (Call of Duty: Black Ops multiplayer)
            └─ bo1-zombies (Call of Duty: Black Ops zombies)

fedora:44
  └─ fedora-baseimage
```

Build the Debian → Wine → game images in order. The Fedora image is independent.

## Build and push

Images are built and pushed only by GitHub Actions (there are no local build
scripts). The `FROM` lines in the Dockerfiles reference the maintainer's
published images (for example `caaarrrlll/debian-slim-baseimage:trixie-latest`);
to build the whole chain from your own bases, change those `FROM` lines.

CI is `.github/workflows/build-images.yml`; the images it knows are listed in
`.github/images.json`. On a push it rebuilds only the affected images and
everything built on them, in dependency order: a Debian change rebuilds
debian → wine → games, a Wine change rebuilds wine → games, and a Fedora change
rebuilds Fedora only. Tag pushes and a **monthly scheduled run** (2nd of each month,
for Debian updates) rebuild everything except Fedora. A manual run builds
the images you name (default `all`) plus everything built on them; tick
`dry_run` to only see the plan. Each run's summary shows what was built and
why. Markdown
files (READMEs, `audit.md`, docs) never trigger a rebuild; add `[skip ci]` to a
commit message to skip the workflow entirely. Every
image is pushed as `latest` plus rollback tags `YYYY-MM-DD` and
`sha-<commit>` (Debian: `trixie-` prefixed), and the image it replaces is kept
as `previous`. To roll back, run the **Retag image** workflow
(Actions → Retag image → e.g. `asa-wine`, `previous` → `latest`) and
force-update the containers in Unraid; no local Docker is needed. CI expects
the `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` repository secrets.

## Layout

- `images/systems/` — shared runtime/base images.
- `images/games/` — per-game images layered on the system images.
- `scripts/` — build/push helpers, plus `unraid-readonly.sh` (allowlist for
  a temporary read-only SSH key on the Unraid host).
- `docs/` — [`operations.md`](docs/operations.md) (setup / update / rollback
  procedures), [`cod4x.md`](docs/cod4x.md) (Call of Duty 4 server on CoD4x's
  official image), [`fluxer.md`](docs/fluxer.md) (Fluxer's official image:
  setup, backups, updates, rollback),
  [`shared-postgres.md`](docs/shared-postgres.md) (an app on a Postgres
  server shared with other apps, moving it),
  [`privacy-comparison.md`](docs/privacy-comparison.md) (Discord vs Fluxer
  vs Stoat, ROADMAP 23), `housekeeping.md` (open checks on the live
  server), `history/`.
- `templates/` — bare Unraid Docker templates to copy into
  `/boot/config/plugins/dockerMan/templates-user/` and fill in: `asa-wine.xml`
  (this repo's ASA image), `bo1-mp.xml` and `bo1-zombies.xml` (this repo's
  Black Ops images), `cod4x.xml` (Call of Duty 4 server, CoD4x's official
  image, guide in [`docs/cod4x.md`](docs/cod4x.md)), `fluxer.xml` (Fluxer's official image, guide in
  [`docs/fluxer.md`](docs/fluxer.md)),
  `caddy.xml` (Caddy with the Cloudflare DNS module, upstream image) and
  `note-taker.xml` (Note Taker web server; a copy of the template in the
  [note-taker](https://github.com/Caaarrrlll/note-taker) repo, which is
  authoritative). Generic defaults only, no server-specific details.
- `AGENTS.md` — contributor/agent overview, including the doc-alignment checklist.
- `CLAUDE.md` — Claude Code entry point; imports `AGENTS.md` and adds local-environment notes.
- `.gitattributes` — line endings (LF for shell scripts and Dockerfiles,
  CRLF for Windows `.bat`/`.ps1`).
- `.serena/` — config for the Serena code-navigation tool used by coding
  agents (local cache and overrides are git-ignored).
- `HISTORY.md` — dated record of significant changes and why they were made.
- `ROADMAP.md` — known issues and improvements parked for later (completed
  items: `ROADMAP_HISTORY.md`).
- `RATE_LIMIT_TRACKER.md` — live checklist of the current multi-step task
  (completed: `RATE_LIMIT_TRACKER_HISTORY.md`).

Each image directory has an `audit.md` tracking its snapshot and changes.
