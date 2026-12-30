# History

Consolidated, dated record of significant decisions and upgrades for these
Docker images. Detailed working notes live in the referenced files; when a
long-running upgrade finishes, its tracking document is moved under
`docs/history/` with a date-first name (for example
`docs/history/2026-11-07-ntsync-wine11.md`) so entries sort chronologically,
and referenced from this file.





## 2026-12-28 — Call of Duty servers added (not tested yet)

- **Why:** the maintainer wants private Black Ops lobbies with friends who
  own the game (ROADMAP 27).
- **What:** two images, `bo1-mp` and `bo1-zombies`, built from one Dockerfile
  in `images/games/bo1-docker` (Plutonium under Wine), each with an Unraid
  template. CI gained an optional `target` per image in
  `.github/images.json`, so one Dockerfile can make several images.
- **Call of Duty 4 (2007):** template `cod4x.xml` and guide `docs/cod4x.md`
  for CoD4x's official image. No image of ours, because it already runs
  natively on Linux and is maintained.

## 2026-12-13 — Fluxer: fluxer-aio retired (official image in use)

- **Why:** Fluxer no longer publishes the Compose bundle fluxer-aio was
  built from, so it would get no further releases or security fixes;
  Fluxer's own single-container image does the same job.
- **What:** the official image runs on Unraid with `templates/fluxer.xml`
  (guide `docs/fluxer.md`), on a new database on the shared PostgreSQL.
  fluxer-aio is gone on Unraid; in the repo its image folder, template,
  `.github/images.json` entry, Retag entry and the Fluxer release watch
  workflow were removed, and its README/audit and the migration plan were
  archived in `docs/history/2026-12-13-fluxer-*`. Docker Hub tags stay.
  No app image is built here any more. ROADMAP 26 closed.
## 2026-12-13 — ASA: automatic recovery from SteamCMD "state is 0x6"

- **Why:** every first game update after a fresh install failed with
  `state is 0x6` and the servers started on the old game version; the fix
  was a manual delete of `steamapps`.
- **What:** SteamCMD runs under a lock (one server at a time on the shared
  install); on `0x6` the container renames `steamapps` and retries once,
  and sleeps instead of starting on old files if that fails. Confirmed on
  Unraid on 2026-12-12 and 2026-12-13. A cheaper first step (clearing
  SteamCMD's `appcache`) was tested and didn't help, so it was removed.
  ROADMAP 22 closed.
## 2026-12-09 — Roadmap tidy-up

- **ROADMAP 14 (Wine vs Proton) closed** by the maintainer: no benefit in
  moving the ASA servers to Proton (research:
  `docs/history/2026-11-21-asa-proton-research.md`).
- **ROADMAP 19 and 21** (Fluxer federation, move to a small host) parked
  until further notice; 1 and 18 (watchdog, coordinated updates) stay
  parked.
- **ROADMAP 23 (privacy comparison) closed**; its follow-up is ROADMAP 26.
- **asa-wine: GameAnalytics log filter and stop fix** (ROADMAP 24, 25).
  Why: GameAnalytics debug lines filled the container log (17 game lines in
  2000), and stops were force-killed by Docker (exit 137) after a
  successful save because the stop handler hung after DoExit.
  What: new `GA_LOG_FILTER` (default `1`, template toggle) filters the debug
  lines (confirmed on Unraid). Stop handler: the first guess (`rcon` hanging)
  was wrong; the live test's new log lines showed the hang is `pgrep`, which
  blocks while ARK frees ~15 GB at exit (Linux blocks `/proc/<pid>/cmdline`
  reads then). Capping `pgrep` with `timeout` didn't help (the blocked read
  is uninterruptible, tested on Unraid), so after DoExit the handler no
  longer scans processes: it notes ARK's PIDs at the start of the stop and
  checks them with `kill -0`; `rcon` keeps a `timeout -k 2` guard. That
  test still stalled after 5 s: starting **any** process (even `sleep`)
  stalls while ARK frees its memory, so the wait loop now pauses with the
  builtin `read -t 1` and starts no processes after DoExit. That still
  stalled (even built-ins), so the stall is the whole container while ARK
  frees ~15 GB, outside the script. **Accepted as harmless** (the world is
  saved before it); ROADMAP 24 and 25 closed. The template's stop timeout
  went back to 60 s: 120 s only made every stop wait longer. Template: new advanced
  field "Hide GameAnalytics Log Lines".

## 2026-12-01 — Fluxer: official image replaces fluxer-aio (in progress)

- **Why:** Fluxer stopped publishing the Docker Compose bundle that
  fluxer-aio copies its components from (`docs.fluxer.com/compose/latest`
  answers HTTP 410; the weekly release watch failed on 2026-11-30). The last
  bundle release, 2026.1124.80040, gets no further releases or security
  fixes. Fluxer now ships one official container (`ghcr.io/fluxerapp/fluxer`)
  that does what fluxer-aio did, works with an external PostgreSQL and a
  reverse proxy, needs no Redis, and runs on amd64 and arm64.
- **Decided (maintainer):** fresh start (the instance was unused), a new
  database on the shared PostgreSQL server, release watch disabled.
- **Done so far:** plan (`docs/history/2026-12-13-fluxer-official-migration.md`), bare template
  `templates/fluxer.xml` and guide `docs/fluxer.md`. fluxer-aio is retired
  after the new instance has run for a week (ROADMAP 26).
## 2026-11-28 — ASA stop timeout 120 s, autosave confirmed

- **Why:** an ASA server was force-killed by Docker (exit 137) after
  its `SaveWorld` had succeeded and `DoExit` was sent, while the game was
  still closing. The save was safe, but a force-kill at that point could
  catch the server mid-write.
- **What:** the template's `--stop-timeout` raised from 60 s to 120 s
  (`templates/asa-wine.xml`, ASA README). Template only, no image change;
  the maintainer applies it to the live templates at the next planned
  update.
- **Autosave confirmed** (housekeeping item 8): ARK saves every 15 min even
  with nobody online; it doesn't log this, so check the main `.ark` file's
  time.
## 2026-11-21 — Code-style reformat of our scripts and Dockerfiles

- **Why:** the maintainer adopted a global readability standard for shell,
  batch, PowerShell and Dockerfiles (one statement per line, `if` blocks
  instead of `&&`/`||` shortcuts, 4-space indent, split long lines,
  commented sections, sorted one-per-line package lists). It applies only to
  files we author; upstream, vendored or generated files (e.g. fluxer-aio's
  `upstream/env/`) are left alone.
- **What:** all 5 Dockerfiles, the ASA scripts, fluxer-aio's own scripts and
  s6 `run` files, and `scripts/`. A new `.gitattributes` fixes line endings
  (LF for shell/Dockerfiles, CRLF for `.bat`/`.ps1` working copies).
- **Behaviour unchanged**, checked per file: Dockerfiles compared instruction
  by instruction; scripts run old vs new in stubbed simulations with
  identical transcripts (incl. the ASA stop handler under a real SIGTERM and
  every Wine launch argument).
- **One fix as a side effect:** `scripts/docker-updater.bat` had LF line
  endings, which made `cmd.exe` fail at its first `call :buildpush` ("cannot
  find the batch label"), so it never worked. With CRLF it now builds and
  pushes in order.
- **Local build scripts removed** (same day, maintainer's decision):
  `scripts/docker-updater.sh` / `.bat`, the VS Code "Docker: Build & Push All"
  task and the `DOCKERHUB_USER` docs/guardrails. Images are only built by
  GitHub Actions; if the repo ever leaves GitHub, port the CI instead of
  reviving local scripts.
- **CI driven by one list of images** (ROADMAP item 16). Motivation: each
  new image needed copied workflow steps, longer hand-written conditions and
  special inputs (`fluxer_only`, `build_fedora`). Now `.github/images.json`
  lists the images and their parents, `.github/scripts/plan-builds.py`
  decides what to build (same rules as before: dependents follow their base,
  `*.md` ignored, CI-file changes and tag/monthly runs build everything
  non-opt-in, Fedora opt-in) and shows the plan in the run summary, and one
  composite action builds every image. Images on the same level (Wine,
  fluxer-aio) now build in parallel. Manual runs take an `images` list and a
  `dry_run` switch. Adding an image is one list entry.
- **fluxer-aio backs up its database before every Fluxer update** (ROADMAP
  item 17). Motivation: Fluxer migrates its database on start and updates now
  arrive regularly. Maintainer's rules: backups inside the fluxer-aio data
  folder; a failed or invalid backup blocks start-up with a log message; keep
  3; validate every backup (archive list + full read + SHA-256, re-checked on
  every start); a corrupt backup must never cause a good one to be deleted,
  and the last good one stays at least until the next successful update.
  The release counts as good only after the health check passes (10 min).
  The shared Postgres was converted to a plain Postgres 18 server the same
  day; the image ships the matching 18 client.
- **Operations guide for anyone** (`docs/operations.md`): setup, updates,
  manual rebuilds and rollback as plain steps in the GitHub/Unraid web UIs,
  linked from the README. Motivation: the maintainer can't know who (or which
  assistant) will run this later, so procedures must not depend on a specific
  agent or on repo history. Made a rule in AGENTS.md (Conventions + the
  docs-alignment checklist).
- **Monthly scheduled rebuild** of all images (2nd of the month, 04:23 UTC):
  Debian ships point releases about every two months and security fixes
  continuously, and the base image runs `apt-get upgrade` on every build, so
  a monthly run keeps every image within about a month of Debian. The
  maintainer chose to rebuild **everything** that follows Debian (Wine, ASA,
  fluxer-aio), not only the base, because rollback is easy (`:previous`,
  date/`sha-` tags, Retag workflow). Weekly was rejected as churn.
- **Wine vs GE-Proton for ASA researched and parked** (ROADMAP 14).
  GE-Proton now runs without Steam (`proton run` directly), but nothing shows
  it runs the ASA server better or with less RAM than Wine 11 + NTSYNC, the
  idle crashes that prompted the item are fixed under Wine, and Proton's
  self-upgrading prefix conflicts with the shared install. Parked until a
  Wine-specific problem appears; see `docs/history/2026-11-21-asa-proton-research.md`. Item 9
  (`screen`/`xvfb`) unblocked and done the same day: both packages removed
  from `asa-wine` (`7ce1b33`, `ae4af3c`), each tested on Unraid with no new
  warnings. Smaller image only; no RAM change.

## 2026-11-20 — Repo scope after fluxer-aio, CI direction

- **Scope confirmed.** Game servers stay the repo's main focus; self-hosted
  apps (`images/apps/`, currently fluxer-aio) are a secondary area. The chat
  bot is a separate project with its own code, CI and image,
  [Caaarrrlll/botsu](https://github.com/Caaarrrlll/botsu); this repo only
  links to it. fluxer-aio is considered finished and running (text chat
  confirmed by the maintainer, bot voice through its LiveKit confirmed in
  botsu's roadmap); further work there is infrastructure-side.
- **CI direction (ROADMAP item 16).** Motivation: adding fluxer-aio needed
  copied steps, longer conditions and a special `fluxer_only` input. Planned:
  one list of images drives the workflow; dependents rebuild transitively
  (Debian -> wine, asa, fluxer-aio; Wine -> asa); a monthly Debian rebuild
  instead of none (weekly was rejected); manual runs name images. The local
  `docker-updater` scripts will be removed: GitHub Actions is the only build
  path, and a move off GitHub would mean porting CI, not reviving them.
- **Process rule:** doc-only commits always carry `[skip ci]`.
- **Fluxer release watch.** Fluxer publishes several bundles a day, so
  fluxer-aio does not rebuild automatically on each one. A weekly (and manual)
  workflow bumps to the newest bundle with `upstream/bump-release.py`,
  test-builds it and opens a pull request; merging is the maintainer's
  decision, because Fluxer migrates its database on start. The bundle is
  found via `docs.fluxer.com/compose/latest`, since Fluxer's GitHub releases
  also include desktop and per-service releases.

## 2026-11-18 — GameAnalytics log flood, agent tracking setup, repo rename, fluxer-aio

- **New image `fluxer-aio`** (`images/apps/fluxer-aio`, template
  `templates/fluxer-aio.xml`): Fluxer chat in one container. Motivation:
  Fluxer's official self-hosting is a ~20-container Compose stack, and the
  maintainer wanted a single Unraid container that reuses their existing
  Postgres, Redis and Caddy. Stoat (ex-Revolt) was compared and set aside: it
  needs MongoDB, RabbitMQ and MinIO and a 100-port UDP range for voice. A
  plain template could not deploy either stack; a wrapper was judged worth it
  for Fluxer because every official Fluxer image is Debian trixie (same base
  as ours), so components are copied from the pinned official images rather
  than compiled. Key choices: settings generated from the release's compose
  file (`upstream/gen-env.py`) instead of hand-copied; uploads on disk (no
  SeaweedFS); worker embedded in the api; smaller Postgres pools (api 10,
  users 5, messages 5) because the database server is shared; secrets
  generated once into `/data/secrets.env`. CI gained a `fluxer_only` manual
  input so it can be built without rebuilding the ASA chain. Research and
  simulation record: `RATE_LIMIT_TRACKER.md` / `_HISTORY.md` ("Fluxer").
- **Temporary read-only Unraid access** for the build:
  `scripts/unraid-readonly.sh`, an SSH forced-command allowlist (no shell, no
  env vars in `inspect`), revoked when the build is done.
- **Repo-wide redaction rule**: nothing committed may name the maintainer's
  server (host, shares, real paths, container names, IPs, weaknesses);
  trackers and archives were redacted on this date.

- **Repo renamed** `carl-gaming-dockers` → `carl-homelab-dockers`. Motivation:
  the maintainer wants one place for all their own homelab images and Unraid
  templates (for example future Fluxer / Stoat templates), not only the ASA
  chain. Plain upstream wrappers (such as Caddy) stay template-only and are not
  built here; larger projects with their own code (a planned multi-platform
  chat bot) get their own repo. Docker Hub image names are unchanged. The
  `org.opencontainers.image.source` labels and the template's
  Support/Project/TemplateURL/Icon now use the new name; the label change was
  committed with `[skip ci]` and ships with the next real build.
- **Templates made bare.** The maintainer's live templates now live outside
  this repo, and server-specific details (share names, real paths, cluster
  mod list, helper-script references) should not be published here.
  `templates/` now holds generic templates to copy into Unraid:
  `asa-wine.xml` (generic defaults, `NTSYNC=0`, no mods) and a new
  `caddy.xml` for `caddybuilds/caddy-cloudflare` (Caddy replaces Nginx Proxy
  Manager; upstream image, nothing built here). Dated history entries and
  archives keep their original wording as a record.

- **Problem:** every ASA server logged `SQLITE3 FINALIZE ERROR: database disk
  image is malformed` and `Database too large. Event has been blocked.` every
  ~8 s. Cause: ARK's GameAnalytics database
  (`WINE64/drive_c/users/steam/AppData/Local/GameAnalytics/<key>/ga.sqlite3`,
  6.7 MB) lives in the shared Wine prefix, so all 13 servers wrote to one
  file. Harmless to saves, but it buried the useful log lines.
- **Fix:** the template gives each container its own in-memory copy of that
  folder (`--tmpfs …/GameAnalytics:rw,size=64m,mode=1777`): never shared,
  empty on every start, no host folders, no image rebuild. Rolled out with a
  new `asa-rollout.sh` on a network share (stop all with save → move the old
  folder aside → `align-asa-templates.sh` → recreate one at a time with
  Unraid's `update_container`, waiting for each SteamCMD step; only the
  servers that were running are restarted). Verified live the same morning:
  each container has its own `tmpfs` database, the shared folder stays empty,
  and the error flood is gone. ROADMAP item 15 (now in `ROADMAP_HISTORY.md`).
- Agent tracking adopted from the `angular-template` project:
  `RATE_LIMIT_TRACKER.md` (+ history), `ROADMAP_HISTORY.md`, and AGENTS.md
  rules for reading order, the tracker and verification.

## 2026-11-17 — ASA image cleanup, Unraid template, uncached CI

- `images/games/asa-docker` moved further away from the generic ich777-style
  SteamCMD container toward an ASA-only image:
  - Removed the unused `GAME_PARAMS` env. Server flags now come only from
    `GAME_PARAMS_EXTRA` plus the dedicated map/session/cluster/mod variables.
  - `VALIDATE` is now declared once, as `false`. Only `true` triggers
    SteamCMD `validate`.
  - README rewritten to match the current image.
- New `GB_FORCE_RESTART` env (default `0`), always passed as
  `-GBUsageToForceRestart=<value>`. `0` keeps forced restarts disabled.
- `ulimit`: the no-op `ulimit -n 2048` in the Dockerfile `RUN` was removed,
  because limits set during a build don't carry into the running container.
  `start-server.sh` now sets `ulimit -s 8192` before launching Wine. The
  open-files limit, if ever needed, belongs in the template's Extra
  Parameters (`--ulimit nofile=…`).
- **Motivation:** the server was crashing on newer maps (Astraeos, Lost
  Colony) after sitting idle for a long time. The host and container changes
  below are all attempts to prevent that; they are not yet confirmed as a fix
  (tracked in `docs/housekeeping.md`).
- Host `vm.max_map_count` raised to **1048576**. `start-server.sh` and the docs
  now recommend that value; the script's hard minimum stays at 256000.
- Host: a swapfile on the cache drive (`/mnt/cache/swapfile`), enabled by an
  Unraid User Script on every reboot, together with the map count.
- Container: `--shm-size=4g` added to the template's Extra Parameters
  (Docker's default `/dev/shm` is 64 MB).
- Added `templates/asa-wine.xml`, the Unraid template that is now the
  **standard for the cluster's ASA servers**, verified against all 13 live
  templates: privileged (exposes `/dev/ntsync`, so no `--device` flag and a
  graceful fallback if the module is missing), `--restart=unless-stopped
  --shm-size=4g`, `NTSYNC=1`, `VALIDATE` as a `false|true` dropdown, shared
  paths, one shared cluster ID, ports `7760+n` / `27000+n`, base mods, no
  RCON port.
- Live templates: a dead-template cleanup removed 26 unused Unraid templates
  (Scryer and Weaver kept). The 13 ASA templates get aligned to the standard
  by `align-asa-templates.sh` on a network share. That script also fixes Gen1's
  ports (it used Bjarnheim's 7771/27011), adds NTSYNC and `--shm-size=4g`
  everywhere, fixes the "Scorched" spelling, removes stale variables, and
  applies the mod decisions: Lily's Reusables (930436) parked and removed,
  Auto Dino Wipes (947733) added to Gen1. Tracked in housekeeping item 5.
- Permissions aligned to Unraid's convention (`nobody:users`, folders 777,
  files 666 via `UMASK=000`). The recursive `chmod 770` on every start and the
  `DATA_PERM` env were removed (they made every file executable and produced a
  mix of `rwxrwx---` and `rw-rw-rw-` files), and the blanket `chown -R` became
  "only files with the wrong owner", so starting one server no longer
  rewrites the whole shared install. Existing files get a one-time host
  clean-up (see the ASA README, "Permissions").
- Per-server log files: new `LOG_PREFIX` env (blank = map name). Each server
  writes `ShooterGame/Saved/Logs/<prefix>-ShooterGame.log` via `-LOG=`
  (verified on the live `ASAAstraeos` server first), so servers sharing the
  install no longer overwrite one `ShooterGame.log`. The container follows the
  file with `tail -F` and falls back to `ShooterGame.log` if it never
  appears.
- Launch arguments are now built as a bash array, so server names and
  passwords with spaces or `*` reach ARK intact (`?` is still ARK's separator
  and can't be used). The literal quotes around `SessionName` were dropped.
- Rollback tags: CI now also pushes `YYYY-MM-DD` and `sha-<commit>` tags
  (`trixie-…` for Debian) next to `latest`, so the Unraid template can be
  pinned back to a known-good image. Before each rebuild, CI also copies the
  current `latest` to `previous` registry-side, and a manual **Retag image**
  workflow can point any tag (for example `latest`) at an older build, so
  builds, tagging and rollbacks all run on GitHub and Docker is no longer
  needed on the maintainer's PC.
- Cleanup: image `source` labels point at this monorepo; ASA gained a
  `licenses` label and `LICENSE`; local build scripts skip Fedora unless
  `BUILD_FEDORA=1` (matches CI); base image READMEs rewritten; workspace
  lists `templates/`, `docs/`, `scripts/`; template drops the separate
  Cluster Files mapping (cluster data lives in the shared install).
- **Save on stop:** stopping a container used to send ARK a plain `SIGTERM`
  (no reliable save), and Docker force-killed it after 10 s. Now `start.sh`
  sends RCON `SaveWorld` then `DoExit`, with `SIGTERM` only as a fallback;
  the template sets `--stop-timeout=60`. RCON (`RCON_PORT`, 27020, never
  mapped) and the autosave interval (`AUTOSAVE_MINUTES`, 15) are passed on the
  launch URL, so they no longer depend on the shared, partly outdated live
  `GameUserSettings.ini`. RCON client: `gorcon/rcon-cli` 0.10.3, pinned by
  SHA-256. The first live stop test made **no** save: the stop trap ended the
  `su` session before saving, and `pidof` didn't find the Wine process. Fixed
  the same day (save first, `pgrep -f`, session ended last). Re-test on the
  fixed image passed: `SaveWorld: World Saved`, then SIGTERM after `DoExit`
  (ARK under Wine doesn't exit within 15 s, which is harmless once saved).
- Small script fixes: `DEBUG` check no longer errors on an empty value,
  SteamCMD is downloaded over HTTPS, and the Dockerfile uses `COPY`.
- `ROADMAP.md` added (risk-rated open items); `AGENTS.md` gained a
  doc-alignment checklist.
- Decision: automatic crash restarts (ROADMAP item 1) are **parked**. With
  a shared install, a naive watchdog could run SteamCMD under running servers,
  so it needs a proper planning session first. Crashes are restarted by hand
  until then. All of today's changes need a server test before further
  roadmap work (housekeeping item 7).
- CI path filter ignores `**/*.md`, so README/audit/doc edits no longer
  rebuild images.
- CI: every image build now uses `pull: true` + `no-cache: true`, so base
  image and package updates are always picked up.

## 2026-11-07 — Unraid 7.3.4 upgrade + NTSYNC end-to-end

- Unraid upgraded **7.2.9 (kernel 6.12.90) → 7.3.4 (kernel 6.18.58)**, Docker
  engine 28.8.2. Kernel 6.18 ≥ 6.14, so the **NTSYNC** sync driver is available
  on the host for the first time.
- Host: `modprobe ntsync` verified, `/dev/ntsync` created, persistence added to
  `/boot/config/go`.
- `images/systems/wine-base` switched from Debian's packaged Wine (`wine-10.0`,
  no NTSYNC) to the WineHQ repo (`winehq-stable` = **Wine 11.0**, NTSYNC as a
  headline feature). Plain Wine kept on purpose — Proton required Steam logins
  and was painful in early Docker builds.
- `images/games/asa-docker` gained the `NTSYNC` env flag (`0`/`1`, mirrors
  `DEBUG`): validates `/dev/ntsync` at container start, exports
  `WINENTSYNC=1`, and falls back to ESync/FSync with a log warning when the
  device is missing.
- Unraid template: `NTSYNC=1` + Extra Parameters `--device=/dev/ntsync`.
- Result: end-to-end chain verified live (`lsmod` → device → flag → `wine-11.0`
  → `ArkAscendedServer.exe`). Idle CPU ~2.7–2.9% of one core vs ~high-3%
  before. Working notes: `docs/history/2026-11-07-ntsync-wine11.md`; open
  follow-ups: `docs/housekeeping.md`.

## 2026-11-07 — Monorepo migration

- The four image repositories (`docker-debian-baseimage`,
  `docker-fedora-baseimage`, `wine-baseimage`, `docker-steamcmd`) were
  consolidated into this repo via `git subtree` (history preserved under
  `images/`).
- Root CI (`.github/workflows/build-images.yml`) replaces the local
  `docker-updater` scripts for releases; builds/pushes run in dependency order
  (debian → wine → asa) with path-based selective rebuilds; validated with a
  full build and Docker Hub deploy on 2026-11-07.
- Old repositories retired via GitHub archive on 2026-11-07 (tags/releases
  remain on Docker Hub).
- Layout reorganised into `images/systems/` + `images/games/` (commit
  `04d4421`); per-image `audit.md` snapshots live alongside each Dockerfile.

## 2026-04/05 — Initial images (pre-monorepo)

- `caaarrrlll/debian-slim-baseimage:trixie-latest` — slim Debian base en_US
  locale, minimal packages.
- `caaarrrlll/wine-baseimage:latest` — Wine layered on the Debian base
  (`i386` enabled, winbind-friendly).
- `caaarrrlll/asa-wine:latest` — SteamCMD + ARK: Survival Ascended (app id
  `2430930`) for Unraid (`UID`/`GID` remap, `/serverdata` volumes).
- `caaarrrlll/fedora-baseimage:latest` — independent Fedora base, currently
  unused and excluded from CI (parked, see `docs/housekeeping.md`).
