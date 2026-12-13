# Rate Limit Tracker — History

Historical record of completed tasks. The live checklist is
`RATE_LIMIT_TRACKER.md`. Archive only: read it when a task needs past context,
not as instructions.

Maintenance rule (see the live tracker): after a task is confirmed complete,
move its checklist section here, newest first.

---

## ROADMAP 26: fluxer-aio → official Fluxer image (done 2026-12-13)

Plan: `docs/history/2026-12-13-fluxer-official-migration.md`. fluxer-aio is off and unused.

- [✓] 1. Plan written (docs/fluxer-official-migration.md; ROADMAP 26, AGENTS,
  README updated)
- [✓] 2. Maintainer decided (2026-12-01): **fresh start**; **new database on
  the shared PostgreSQL**; release watch schedule off. Do steps 0-2.
- [✓] 3. Step 0: release watch disabled (`gh workflow disable
  fluxer-release-watch.yml`, 2026-12-01; re-enable with `gh workflow enable`)
- [✓] 4. Step 1: release 2026.1201.31153 files + operator docs read; mapping
  and findings in the plan doc ("Step 1 findings")
- [✓] 5. Step 2: `templates/fluxer.xml` (XML parses, redaction grep clean) +
  `docs/fluxer.md`; linked from operations.md, AGENTS.md, README.md
  - not tested on Unraid; open checks for the first start: bundled
    PostgreSQL stays off, PostgreSQL 18 works
- [✓] 6. Steps 3-5 on Unraid (maintainer): prepare, first start, tests
  - 2026-12-13: in use for testing, ~730 MB RAM with one community; keys
    set; push relay accepted; nightly DB dump skipped (decision)
  - 2026-12-01: container created (HTTP on fluxer-aio's old host port, 8080
    was taken); `fluxerd ps`: no bundled PostgreSQL, api still starting;
    setup token printed. The `CREATE DATABASE` had been missed (rust logged
    `database "fluxer2" does not exist`); after creating it, all parts
    `healthy` (PostgreSQL 18 OK). Read-only access now covers `fluxer`.
  - ON HOLD (maintainer, 2026-12-01): testing later. When resuming: admin
    account (setup token), sign-in via the domain, text, upload, GIF/YouTube
    keys, voice from outside the LAN, botsu with a new token, a built-in
    backup runs, plus a nightly DB dump of `fluxer2` (docs/fluxer.md)
  - From ROADMAP 23 (closed 2026-12-09): check the outside contacts on the
    official image (STUN default, update check off, push relay off) and
    settle the iOS push question before enabling the push relay
- [✓] 7. Step 6: retire fluxer-aio in the repo (maintainer, 2026-12-13: retired
  on Unraid; container gone). Keys (Klipy/YouTube) set, push relay accepted;
  nightly DB dump skipped for now (self-hosted not in use yet)
  - [✓] 7a. CI: images.json, Retag list, build-images.yml comments,
    fluxer-release-watch.yml deleted; JSON OK, planner dry run OK
  - [✓] 7b. images/apps/fluxer-aio + templates/fluxer-aio.xml deleted; README
    and audit archived as docs/history/2026-12-13-fluxer-aio-*.md;
    .gitattributes, workspace, debian-base comment updated
  - [✓] 7c. Docs: AGENTS, README, CLAUDE.md, operations.md, shared-postgres.md,
    fluxer.md updated; ROADMAP 26 + plan doc to history; HISTORY entry
- [✓] 8. Step 7: fluxer-aio container removed on Unraid (2026-12-13).
  Optional, any time: drop the old `fluxer` DB, rename `fluxer2` -> `fluxer`,
  update the URL (noted in the archived plan)

---

## Build `caaarrrlll/fluxer-aio` (2026-11-18; closed 2026-12-13, image retired)

**Status 2026-11-20:** steps 1-9 done; fluxer-aio runs healthy; release
watch live (PR #1 open). Open: step 10 (revoke the SSH key: NOT yet,
maintainer's call). ROADMAP item 16 (CI redesign) must keep the release
watch working (it relies on a push to main rebuilding fluxer-aio).
**2026-11-21:** maintainer reports the shared-Postgres conversion done.
Verified on Unraid via read-only access: fluxer-aio restarted 10:50 UTC,
`healthy`, both Rust DB pools "connected to Postgres" (database `fluxer`);
only start-up `Connection refused` errors 0.5 s after start (NATS not up yet,
retried). Next: ROADMAP item 17 (needs the new server's Postgres major
version for its `pg_dump` client), then merge PR #1.
**On hold 2026-11-20:** the maintainer is doing the shared-Postgres conversion
(separate project) first, then returns for ROADMAP item 17 (backup -> upgrade
-> verify -> clean up) before merging PR #1. After the conversion: check the
`fluxer` database/role came across and the container's Postgres settings
still match (read-only `logs`/`inspect`/`health`).

Fluxer in one Unraid container, using the maintainer's existing Postgres 18, Redis and
Caddy (reached via the host IP). Research and decisions:
`RATE_LIMIT_TRACKER_HISTORY.md` ("Fluxer / Stoat"). Upstream reference:
release `2026.1118.90548` compose bundle (official images pinned by digest).

- [✓] 1. Read-only Unraid access (revocable SSH key)
  - [✓] 1a. `scripts/unraid-readonly.sh` written (2026-11-18)
    - Allows: help, ps, logs <c> [1-2000], inspect <c> (no env), stats,
      ls [subpath] under /mnt/user/appdata/fluxer-aio, health (`/_health` on the host port mapped to container 8080).
      Containers: fluxer-aio, Caddy, Redis. Requests logged to syslog (tag
      `claude-readonly`).
    - Verified: `bash -n`, LF-only; stubbed simulation (27 cases): allowed
      requests reach docker/curl stubs; refused: other commands/containers,
      `;` `$()` newline, `..`, extra args, line limits, symlink escape.
      Simulated on Windows Git Bash, not tested on Unraid.
  - Key generated by maintainer 2026-11-18 (ed25519, no passphrase; path in
    Claude's memory, not here).
  - Script handed over via the maintainer's network share (not committed at
    the time, maintainer's choice); sha256 checked on arrival.
  - Installed by maintainer 2026-11-18: script at
    `/boot/config/claude-readonly/` (sha256 matched), key line in
    `/root/.ssh/authorized_keys` (-> `/boot/config/ssh/root/`, persists).
  - Live checks 2026-11-18 (via the key): ps, logs, stats, plain login (help
    only) OK; `uname -a`, a non-allowlisted container, port forward refused.
    Bug: `inspect` failed on containers without a healthcheck -> fixed
    (`index .State "Health"`); `health` first used a hard-coded host port.
  - [✓] 1b. Installed + verified on Unraid via read-only access (2026-11-18)
    - Fixed script re-copied (sha256 matched); `inspect` OK without env;
      `health` -> nothing listening yet (expected).
      Syslog shows sshd forced-command sessions + `claude-readonly` entries.
    - Redaction pass (maintainer rule): `health` now looks up the host port
      with `docker port fluxer-aio 8080/tcp`, so the script holds no
      server-specific port. Re-copied and verified on Unraid via read-only
      access 2026-11-18 (`health` -> "port 8080/tcp is not published").
  - [✓] 1c. Docs: CLAUDE.md (read-only access bullet), AGENTS supporting files,
    README layout (2026-11-18)
- [✓] 2. Map the upstream images (2026-11-18, release 2026.1118.90548; registry
  configs + small layers read from ghcr, compose bundle read; nothing run)
  - All Debian trixie (same glibc as our debian-base) except fluxer-static
    (Alpine; only its files + Caddyfile are needed). What to copy:
    - api (`fluxer-api@sha256:35b9…a2c3`): Node 26.13.0 (`/usr/local/bin/node`
      + `/usr/local/lib/node_modules`, layer 2), app `/usr/src/app/fluxer_api`
      (`node_modules` etc. layer 6, `dist` layer 7, `bin`), `/usr/src/app/tsconfigs`.
      Run `node dist/AppEntrypoint.js`; worker = `dist/WorkerEntrypoint.js` or
      `FLUXER_API_EMBEDDED_WORKER=true`. Needs ca-certificates; `/run/fluxer`
      (0700). Health `GET /_health` on its port.
    - gateway (`fluxer-gateway@sha256:824b…313b`): `/opt/fluxer_gateway`
      release incl. its own ERTS (erts-16.4.0.7), so the 79 MB OTP layer is
      not needed. Needs ca-certificates, curl, libstdc++6. Start
      `bin/docker_entrypoint.sh` (sizes schedulers, requires
      `FLUXER_ERLANG_COOKIE`; `FLUXER_ERLANG_NODE_NAME` default
      `fluxer_gateway@127.0.0.1`, dist port `FLUXER_ERLANG_DIST_PORT` 8081,
      epmd 4369). nofile 65536. Health `GET /_health/ready`.
    - media-proxy (`fluxer-media-proxy@sha256:2742…ec65`): binary
      `/usr/local/bin/fluxer-media-proxy` + own libs `/usr/local/lib`
      (custom libheif; run `ldconfig`). apt: tini libcurl4t64 libvips42t64
      libwebp7 libwebpmux3 libwebpdemux2 liblcms2-2 libyuv0 libde265-0
      libdav1d7 libaom3 libjemalloc2, then `rm -f /usr/lib/*/libheif.so.1*`.
      Env LD_PRELOAD=libjemalloc.so.2, MALLOC_CONF, VIPS_CONCURRENCY=1,
      VIPS_DISC_THRESHOLD=1g. Health `fluxer-media-proxy healthcheck`.
    - fluxer-server (`fluxer-server@sha256:43b5…e44`): `/usr/local/bin/fluxer-server`
      + web app `/srv/app/static` (250 MB). apt: libjemalloc2. Runs
      snowflakes,users,messages,gifs,unfurl,push,app-proxy,admin
      (`FLUXER_SERVER_SERVICES`); ports via `FLUXER_SERVER_<SVC>__...` (bundle:
      svc 18090-18094, admin 18083, app-proxy 8080). Health `fluxer-server healthcheck`.
    - static (`fluxer-static@sha256:144c…1d263`): `/srv/fluxer-static`
      (avatars, badges, desktop incl. spellcheck dictionaries, email, emoji,
      web) + its Caddyfile (file_server, `/_health`, cache headers); serve from
      the internal router Caddy instead of a second Caddy. MIME: Debian
      `media-types` instead of Alpine `mailcap`.
    - NATS 2.14 (JetStream `store_dir`, http 8222 `/healthz`), Meilisearch
      v1.53 (`/meili_data`, `/health`), LiveKit v1.12.0 (config via
      `LIVEKIT_CONFIG`/`LIVEKIT_KEYS`, webhook -> api `/webhooks/livekit`).
  - Compose wiring: 188 shared env vars (`x-fluxer-env`); internal addresses
    to rewrite to 127.0.0.1: `FLUXER_INTERNAL_API_ENDPOINT`,
    `FLUXER_INTERNAL_MEDIA_PROXY_ENDPOINT`, `FLUXER_LIVEKIT_INTERNAL_URL`,
    `FLUXER_NATS_URL`, `FLUXER_SEARCH_URL`, `FLUXER_KV_URL` (external Redis),
    admin/unfurl endpoints in rust-server env, LiveKit webhook URL.
  - Filesystem uploads: `FLUXER_STORAGE_BACKEND=filesystem`,
    `FLUXER_STORAGE_ROOT`, media-proxy `FLUXER_MEDIA_PROXY_STORAGE_BACKEND=local`
    + `_STORAGE_ROOT`; init creates `.staging/{tmp,multipart,trash}`, `.meta`,
    `.layout` = `{"v":1}`; `FLUXER_S3_ENDPOINT` must be empty.
  - Open for step 3: run everything as one configurable UID/GID (upstream
    uses 65532 and 10001); exact `NEEDED` libs of node native modules
    unverified (only provable by CI build + first start).
- [✓] 3. Image `images/apps/fluxer-aio/` (written + simulated; first real test is the CI build in step 5)
  - [✓] 3a. Dockerfile + upstream pin/generator (2026-11-18; not built yet)
    - `Dockerfile`: FROM debian-base; `COPY --from` upstream images pinned by
      digest; s6-overlay 3.2.3.2 + Meilisearch 1.53.0 glibc binary with
      SHA-256 checks (Meilisearch image is musl-linked; NATS, LiveKit, Caddy
      verified static); build-time `fluxer-aio-selftest` (ldd etc.).
    - `upstream/RELEASE` (bundle URL + sha256), `upstream/gen-env.py`
      (stdlib-only compose -> `KEY=EXPR` env files; rewrites internal
      addresses to 127.0.0.1 ports; hoists brace-containing defaults to
      `!literal` lines because bash ends `${A:-{..}}` at the first `}`),
      `upstream/env/{api,worker,gateway,media-proxy,rust}.env` (224/223/237/
      244/470 vars). Prototype eval in bash: all OK, no stray braces.
  - [✓] 3b. s6-overlay services (2026-11-18): oneshot `init-fluxer-aio`;
    longruns svc-{nats,meilisearch,livekit,caddy,media-proxy,fluxer-server,
    api,gateway} with start order nats -> fluxer-server -> api -> gateway;
    log lines prefixed per service. `bash -n` OK.
  - [✓] 3c. Start-up + runtime scripts (2026-11-18; simulated on Windows Git
    Bash with stubbed user/chown/install, real openssl; not run in a container)
    - `fluxer-aio-init`: required settings check, homelab pool defaults,
      user/`/data` layout + object-store `.layout`, 16 secrets generated once
      into `/data/secrets.env` (env wins, warns on mismatch), VAPID pair
      validated, setup token logged once, NATS/LiveKit config. Scenarios:
      missing settings, bad KV URL, first start, second start (secrets
      byte-identical), override warning, half VAPID pair, bad UID: all as
      designed; VAPID public key decodes to a P-256 point.
    - `fluxer-aio-env`: per-service env (generated + overlay). Simulated all
      four services: internal addresses 127.0.0.1, external PG/Redis passed,
      secrets present, no leftover container hostnames or :8080; values with
      `$`/`"` kept literal, `$(...)` in a setting not executed.
    - Router `Caddyfile` (edge proxy mode + static files), `fluxer-aio-healthcheck`
      (every service), `fluxer-aio-selftest` (build-time ldd/versions/caddy
      validate/env eval).
  - [✓] 3d. README (requirements, settings, ports, data, update procedure,
    limitations, licensing), audit.md (snapshot, known issues), MIT LICENSE
    (2026-11-18). Redaction grep clean.
- [✓] 4. Template `templates/fluxer-aio.xml` (2026-11-18): bare/generic; ports
  8080/tcp (HTTP), 7881/tcp + 7882/udp (voice); `/data`; required domain,
  PG host/password, Redis URL (masked); optional PG port/db/user, pools
  10/5/5, LiveKit IP/TURN, UID/GID; ExtraParams `--ulimit nofile=65536:65536`
  (gateway) + `--stop-timeout=60`. Parses (19 Config); redaction grep clean.
  AGENTS/README layout, dependency chain and template list updated.
- [✓] 5. CI: build + push `fluxer-aio`; verify green run (CI green 2026-11-18)
  - [✓] 5a. Workflow (2026-11-18): `fluxer` path filter; keep-previous + build
    steps (on debian/fluxer/workflow change, tag, manual); manual input
    `fluxer_only` skips debian -> wine -> asa. Retag workflow lists
    fluxer-aio. YAML parsed (PyYAML in scratchpad), `if:` conditions re-read.
    AGENTS/README CI text, HISTORY entry, template (step 4) committed with
    `[skip ci]` so the workflow edit doesn't rebuild the ASA chain.
  - Pushed 2026-11-18 (`a571720`, all `[skip ci]`, so no run started).
  - gh CLI installed + logged in by maintainer 2026-11-18 (full path
    `C:\Program Files\GitHub CLI\gh.exe` until VS Code restarts).
  - Run 44372472991: only fluxer-aio steps ran (fluxer_only works); build OK
    until the self-test, which failed only on argon2's `prebuilds/linux-x64/
    argon2.musl.node` (never loaded on glibc). Passed: all binary/gateway
    ldd, versions (node 26.13.0, nats 2.14.10, meili 1.53.0, livekit 1.12.0,
    caddy 2.11.9), `caddy validate`, env eval. Fix: self-test skips non
    linux-x64-glibc prebuilds, requires >= 1 checked module.
  - [✓] 5b. Run 44372903547 (`63a3295`, fluxer_only) GREEN 2026-11-18:
    self-test "all checks passed" (native modules checked: argon2 + sharp
    linux-x64 glibc); pushed `fluxer-aio:latest`, `:2026-11-18`,
    `:sha-63a3295` (715 MB compressed, digest sha256:e52e9dc2…417a). Green = build + self-test passed. On failure: read the
    log, fix, push `[skip ci]`, dispatch again.
- [✓] 6. Release watch (2026-11-20; commits `782aa6b`, `6b95855`)
  - Weekly (Mon 05:17 UTC) + manual; finds the newest bundle via
    docs.fluxer.com/compose/latest; bump script updates RELEASE, Dockerfile
    digests (+ Meilisearch on a new minor), env, audit; test-build without
    push; opens/updates a PR from `auto/fluxer-release` (falls back to a
    compare link if Actions may not create PRs: repo setting currently OFF).
  - Tested on a scratch copy: real bump 90548 -> 162713 (5 digests, env
    unchanged), up-to-date re-run (`changed=false`), Meilisearch lookup.
    Workflow YAML parsed; script py_compile OK.
  - Maintainer allowed Actions to create PRs (repo setting, 2026-11-20).
  - First real run 44715287210 GREEN: bump + test build + self-test passed,
    opened PR #1 "fluxer-aio: Fluxer 2026.1118.162713" (5 digests, env
    unchanged). Merging it is the maintainer's call; after merge: CI
    rebuild, force update on Unraid. (The PR's audit row says
    `_(this change)_`; replace with the merge hash in the next audit change.)
- [✓] 7. Maintainer prep on Unraid (2026-11-18): PG role + DB `fluxer`, reverse
  proxy site, DNS, router forwards TCP 7881 + UDP 7882; personal pre-filled
  template + proxy config staged on the maintainer's share (outside the repo).
- [✓] 8. First start + live test (verified on Unraid via read-only access +
  maintainer report)
  - First start: all 8 services up; init OK; `/data` owned 99:100,
    `secrets.env` 0600 root. One problem: PG role password didn't match the
    template -> api fatal "password authentication failed"; fixed by the
    maintainer with `\password fluxer` (no restart needed; s6 retried).
    After that: users/messages connected (pool 5), api serving, gateway got
    its config, embedded worker runs jobs (`sweepVoiceParticipants` OK),
    no errors/warnings in the log; ~545 MB RAM idle.
  - [✓] Setup token accepted, admin account created, maintainer is in a
    channel they created: **text works** (2026-11-18). Note: the setup page
    tells rexctl users how to show the token; fluxer-aio users read it from
    `/data/secrets.env` (now in the README, uncommitted).
  - [✓] Docker health `unhealthy` although every service works (fixed 2026-11-20)
    - Maintainer output 2026-11-20: `unhealthy: media-proxy` (0.45 s). media-proxy
      itself serves avatars with 200 (log). Probe run by hand:
      `execlineb: fatal: unable to exec ifelse` -> `/command/with-contenv`
      needs s6's `/command` on PATH, which `docker exec` and Docker's
      HEALTHCHECK don't have. Same flaw in the fluxer-server probe.
    - Fix: health check sets PATH incl. /command and reports all failures
      with reasons (simulated: all-ok / one / two failures). Confirmed on
      Unraid before building: old script + that PATH -> `healthy`, exit 0.
    - Committed `ee404f9`; push run 44710843941 GREEN 2026-11-20 (only the
      fluxer-aio steps ran; the old image is now `fluxer-aio:previous`).
    - Maintainer force-updated (a plain "Check for updates" kept the old
      container; Unraid's Advanced View "force update" or `docker pull` first).
      Verified on Unraid via read-only access 2026-11-20: started 09:45:26 UTC,
      `healthy`, streak 0, router 200; only a start-up `connection refused`
      4 s after start.
  - [✓] Voice: bot voice through fluxer-aio's LiveKit works (botsu roadmap,
    2026-11-19). Person-to-person call from outside the LAN and screen share
    not explicitly tested; maintainer considers Fluxer finished (2026-11-20).
  - Klipy + YouTube keys: added by the maintainer on 2026-11-20 (in their own
    template, outside the repo); instance reports `gif_enabled`/`youtube_enabled`
    true; GIF picker + previews work after a client reload. Adding both as
    masked optional fields to the bare repo template: offered, not done.
  - Embedded worker verified (`all_lanes`, cron on); `pg_read_all_settings`
    grant noted as optional in the README.
- Maintainer decisions 2026-11-20 (after reviewing how the catalogue holds up):
  - Repo focus stays game servers; apps (Fluxer, bot) are a secondary area:
    light doc touch only.
  - Remove `scripts/docker-updater.{sh,bat}` (+ VS Code task, DOCKERHUB_USER
    docs/guardrails): CI is the build path. Note (not a roadmap item): if the
    repo ever leaves GitHub, expand CI instead of reviving local scripts.
  - fluxer-aio must keep rebuilding when its base (debian-base) changes
    (already true; keep in the CI redesign).
  - Infrastructure docs (shared Postgres/Redis/Caddy) parked; extend later.
  - fluxer-aio itself is considered finished and working; future changes are
    infrastructure-side.
  - Bot = separate public repo `Caaarrrlll/botsu` (Rust, Discord + Fluxer),
    with its own CI/image (`caaarrrlll/botsu`, Debian bookworm base), docs and
    Unraid template. Self-contained: SQLite in `/data`, no Postgres/Redis/
    proxy. Uses fluxer-aio via `FLUXER_URL` -> `/.well-known/fluxer` and
    LiveKit; its roadmap records bot voice through the self-hosted Fluxer's
    LiveKit working on 2026-11-19. Stays in its own repo (matches HISTORY);
    this repo only links to it.
  - Proposed next task: list-driven CI (images list + planner + build levels),
    removing the updater scripts in the same task. Awaiting go-ahead.
- [✓] 9. Doc pass (2026-11-20, light touch per maintainer): README/AGENTS intro
  (game servers main focus, apps secondary, botsu linked as separate repo);
  CLAUDE/AGENTS: workflow edits also rebuild fluxer-aio, doc-only commits
  always `[skip ci]`; ROADMAP item 16 (list-driven CI, monthly Debian
  rebuild, remove docker-updater scripts) + suggested order; HISTORY
  2026-11-20 entry; fluxer-aio folder in `dockers.code-workspace`.
  Infrastructure docs parked (maintainer). Checks: `git diff --check`,
  workspace JSON parses, redaction grep clean.
- [✗] 10. Revoke the SSH key: dropped (maintainer, 2026-11-28): read-only
  access stays until further notice; CLAUDE.md access note updated
- [✓] 11. Backups path moved (verified 2026-11-28)
  - read-only: `/data/backups` mapped to the new share (rw), old appdata
    `backups/` empty since 2026-11-27, container healthy after restart
  - maintainer: `fluxer-aio-backup list` shows 3 `verified` nightly backups
    (2026-11-22, -23, -28) in the new location
  - no nightly backups for 2026-11-24 to -27: explained, fluxer-aio was
    switched off by the maintainer (not in use yet), so the script skips
    (by design: "not running; no backup taken"). Also: the
    pre-update backup (2026.1120) is already pruned: see step 12
- [✗] 12. Dropped (image retired 2026-12-13). Was: DEFERRED (2026-11-28): fluxer-aio switched off again (not in use
  yet); revisit when the group moves to the self-hosted instance (ROADMAP 23).
  Decision (confirmed on live 2026-11-28: the pre-update backup is
  gone, only nightlies left): nightly backups count toward KEEP=3,
  so the pre-update backup is pruned after three nights. Keep as is, or
  always keep the newest pre-update (`*-to-*`) backup on top of KEEP=3
  (image change to `fluxer-aio-backup` prune)

Previous (2026-11-18): Fluxer / Stoat research
(see `RATE_LIMIT_TRACKER_HISTORY.md`).

Open check (2026-11-26): Astraeos has had multiple successful boots but
still no very long running session (a power outage and game updates kept
restarting it). The long-run check stays open in `docs/housekeeping.md`
item 6.

ROADMAP item 14 research done and parked 2026-11-21 (see
`RATE_LIMIT_TRACKER_HISTORY.md`); item 9 done the same day.
(Old `GameAnalytics.bak-*` folder and `ga-find.txt` removed by the maintainer, 2026-11-18.)

---

## Add the Note Taker template (done 2026-12-02, committed 2026-12-05)

From a handover by the note-taker session. Source of truth:
`deploy/unraid/note-taker.xml` in `Caaarrrlll/note-taker` (`master`, commit `8946631`).

- [✓] 1. Add `templates/note-taker.xml`: copied as is, only the header comment adapted
  - body checked identical to note-taker `origin/master` (diff without the comment)
- [✓] 2. Listed in `README.md` and `AGENTS.md` (`templates/`); 0.3.0 caveat in AGENTS.md
- [✓] 3. Verified 2026-12-02: XML parses (7 configs); grep for server-specific
  values found none; `git diff --check` clean; LF endings. Not tested on Unraid.
- [✓] 4. Committed 2026-12-05 in `5e2a9ba` (swept into a ROADMAP 22 doc commit
  by `git add -A`; content unchanged, `[skip ci]`)

---

## ROADMAP 22: SteamCMD "state is 0x6" (closed 2026-12-13)

Test copy of the broken install made by the maintainer (2026-11-26):
`<test-copy>` (a `cp -r` of the live shared install `<live-install>`, taken
while the update was failing). Fixes are tried only on the copy, from a
separate test container. Real paths/names stay out of the repo.

- [⏳] 1. Maintainer: test container on `<test-copy>`
  - own Unraid template copy: different name, game/query ports, its own
    SteamCMD folder (never the live one; two SteamCMD runs on one folder
    clash), not started with the live cluster's settings that matter
  - first start: confirm the log reproduces `state is 0x6` (SteamCMD's exit
    code isn't logged today; checking it needs an image change, step 4)
- [✓] 2. Fix decided (2026-12-05): remove/rename `steamapps` + retry, from
  the maintainer's manual fix that has always worked (ROADMAP 22). Was: try
  the fixes in ROADMAP 22's order
  - 2026-11-26: option 3 (manifest + `downloading/` removed) started a full
    verify (12.3 GB) then a download; outcome pending. Targeted deletes are
    no real win (steamapps holds only manifest/downloading/temp); plan
    simplified in ROADMAP 22: optional option-1 test, else rename
    `steamapps` + retry once. On hold: maintainer returns to the roadmap soon (re-copy `<test-copy>` from the
  untouched original between attempts if one changes the result)
- [✓] 3. Recorded in ROADMAP 22; design: detect, rename, retry once, else
  sleep mode; flock around SteamCMD (image change, next update window)
- [⏳] 3b. Maintainer: at the next `0x6`, RENAME `steamapps` (don't delete)
  and send `steamapps.bad-*/appmanifest_2430930.acf` and
  `ls -la steamapps.bad-*/downloading` to find the cause
  - 2026-12-05: evidence captured (ROADMAP 22), then `steamapps` deleted by
    the maintainer; appcache test deferred to the next `0x6` (steps in
    ROADMAP 22 "2026-12-05 outcome")
- [✓] 4. Implemented 2026-12-11 in `start-server.sh` (lock, rename +
  retry once, sleep mode) + audit, README, operations.md; `bash -n` OK,
  simulated with stub `steamcmd.sh`/`flock` (normal, 0x6 once, 0x6 twice,
  lock timeout). 2026-12-11 live result: appcache ruled out (not persisted;
  fresh container still failed), rename + retry worked (ARK 98.28 -> 101.9)
- [✓] 4b. Pushed `a37de8f`, CI run 48731883928 green (asa-wine only).
  Verified on Unraid via read-only access 2026-12-11: first server on the new
  image logged `---SteamCMD lock acquired---`, `already up to date`,
  `---SteamCMD lock released---` before ARK started, then a normal start
- [✓] 4c. First real automatic recovery passed (2026-12-12, Lost Colony,
  verified on Unraid via read-only access): `0x6` -> steamapps renamed ->
  `Success! App '2430930' fully installed.` -> ARK 101.9 -> 101.22, server
  started. ROADMAP 22 stays open only for the appcache step (5/6)
- [✓] 5. Cheaper first step built: on `0x6`, move SteamCMD's `appcache` aside
  and retry before renaming `steamapps` (start-server.sh, README,
  operations.md, audit, ROADMAP); bash -n OK; simulated 3 cases OK;
  committed locally, NOT pushed (maintainer)
- [✓] 6a. Pushed `430400e` (2026-12-12); the push's head commit had
  `[skip ci]`, so built by hand: run 48979875101 (`images=asa-wine`) green
- [✓] 6b. Tested 2026-12-13 (Lost Colony, verified via read-only logs):
  `0x6` -> appcache moved -> retry failed again (`Clearing the appcache did
  not help`) -> steamapps renamed -> verify + download. The cache is not
  the cause
- [✓] 7. Fallback finished 2026-12-13 08:52 UTC: `Success! App '2430930'
  fully installed.`, ARK 101.22 -> 101.26 (verified via read-only logs)
- [✓] 8. Appcache step dropped (maintainer, 2026-12-13); recovery is rename +
  retry once; bash -n + simulation OK; ROADMAP 22 closed
- [⏳] 5. Maintainer: test the new image on the test container
- [✓] 6. Done 2026-12-11 (maintainer): live install renamed to the final
  folder name, all templates switched, test copy deleted, maps confirmed in
  game. Was: ON HOLD (maintainer, 2026-12-01). Migration (after the fix is
  live): move all ASA templates from
  `<live-install>` to the final folder name and drop `-new`
  - stop all ASA servers first; the live saves have moved on since the copy,
    so either **rename** the live folder (after removing the test copy) or
    re-sync live -> final with `rsync -a` before switching; never switch
    the servers onto the test copy as-is (progress since the copy is lost)
  - update every template's serverfiles path; start one at a time

---

## ROADMAP 24 + 25: ASA log filter toggle + stop fix (done 2026-12-09)

One image change for `asa-wine` (22 waits for a real failure). Containers
change only when the maintainer Force-Updates them.

- [✓] 1. Code: start.sh (`timeout -k 2`, steps logged after DoExit, comment
  120 s); start-server.sh `log_filter` on wine output + followed log;
  `GA_LOG_FILTER=1` in Dockerfile, README, template, audit; HISTORY, ROADMAP
- [✓] 2. Checks: bash -n OK; XML parses; simulation with an rcon that ignores
  SIGTERM: new handler ends with `---Server stopped---`, exit 143 (9 s when
  the server exits, 29 s when it doesn't); the OLD handler hangs after
  `---Sending DoExit---` exactly like the live logs; filter on/off correct
- [✓] 3. Pushed `988fc69` (maintainer OK); CI run 48260533063 green, built
  asa-wine only
- [✓] 4a. Tested `988fc69` on Lost Colony (2026-12-09): filter works (0 GA
  debug lines); stop still exit 137, hang located in `pgrep` after DoExit
- [✓] 4b. Second fix `6a77bfc`: cap `pgrep` (2 s) + clock-timed waits;
  simulated OK; pushed by the maintainer; CI run 48267584865 green
- [✓] 4c. Tested `6a77bfc` (digest 4e104933… confirmed): still exit 137, same
  last line: blocked pgrep is uninterruptible
- [✓] 4d. Third fix `4bdfd2d`: PIDs noted once, `kill -0` after DoExit,
  progress lines; simulated OK; pushed by the maintainer; CI run
  48269802049 green, digest 556e413f54a9…2676
- [✓] 4e. Tested `4bdfd2d` (digest …c81c2676): exit 137, but logged `Still
  closing after 5 s` first: starting `sleep` stalls too
- [✓] 4f. Fourth fix `e252e5a`: wait loop uses builtin `read -t 1`; pushed by
  the maintainer; CI run 48271879199 green, digest 85b18adf77a3…29b5
- [✓] 4g. Tested `e252e5a` (digest …29b5): still 137, stalls after `Still
  closing after 5 s` even with built-ins only: the whole container stalls
  while ARK frees memory. Accepted as harmless (maintainer)
- [✓] 5. 24 + 25 closed (ROADMAP_HISTORY, audit, HISTORY, README); template
  stop timeout back to 60 s; ops notes §11 updated for one combined
  template update

---

## ROADMAP 23: Discord vs Fluxer vs Stoat privacy comparison (closed 2026-12-09)

Research only. Part 1 = Discord's latest policy (effective 2026-12-15) vs
Fluxer's hosted service. Stoat and self-hosted come later.
Output: `docs/privacy-comparison.md`.

- [✓] 1. Read Fluxer's hosted documents (privacy, terms, AI stance,
  security, company information, licenses; fluxer.app now redirects to
  fluxer.com)
- [✓] 2. Comparison table + findings in `docs/privacy-comparison.md`;
  listed in AGENTS.md / README.md; ROADMAP 23 updated
- [✓] 3. Committed `[skip ci]`; reported to maintainer
- [✓] 4. Part 2: Stoat (hosted) added to `docs/privacy-comparison.md`
  (2026-11-27): EU/UK data location is its one advantage; no E2EE claim and
  much thinner documents (no AI, retention, telemetry or funding statements)
- [✓] 5. Part 3: self-hosted fluxer-aio in `docs/privacy-comparison.md`
  (2026-11-27): outside contacts = Google STUN (server IP, avoidable), Klipy
  and YouTube (our keys), link-preview fetches, push relay only if enabled;
  E2EE only via Fluxer's roadmap (calls 2026, DMs H1 2027)
- [✓] 6. Closed (maintainer, 2026-12-09): the follow-up became ROADMAP 26;
  open points (iOS push, outside contacts on the official image) moved to
  ROADMAP 26's tests

---

## ROADMAP 9 part 2: remove `xvfb` from asa-wine (done 2026-11-21)

`screen` already removed and tested (`7ce1b33`). If Wine display warnings
appear after this, put `xvfb` back (or roll back with Retag `previous`).

- [✓] 1. Remove `xvfb`: Dockerfile, audit.md, ROADMAP 9
- [✓] 2. Commit + push (`ae4af3c`); CI run 44912413172 green, built
  asa-wine only
- [✓] 3. Maintainer tested on Unraid (2026-11-21): no new warnings, server
  joinable, save on stop works
- [✓] 4. Result recorded; ROADMAP 9 moved to ROADMAP_HISTORY.md

---

## ROADMAP 9 part 1: remove `screen` from asa-wine (done 2026-11-21)

Test removing `screen` only; `xvfb` is a later, separate test. First CI
build of the ASA image since the code-style reformat (`a1df1be`, skip ci), so
the live test also covers the reformatted scripts.

- [✓] 1. Remove `screen`: Dockerfile, audit.md, ROADMAP 9
- [✓] 2. Commit + push (`7ce1b33`); CI run 44911523820 green, built
  asa-wine only (levels 0/1 skipped)
- [✓] 3. Maintainer tested on Unraid (2026-11-21): no new errors in the
  start-up log, server joinable, save on stop works
- [✓] 4. Result recorded in audit.md and ROADMAP 9; next: `xvfb` test
  (separate change, not started)

---

## ROADMAP 14: Wine vs Proton / Proton-GE research (done 2026-11-21)

Research only, no image changes. Scope: the ASA server (maintainer did not
widen it). Output: `docs/history/2026-11-21-asa-proton-research.md`, then a decision.

- [✓] 1. Checklist + research doc
  - `docs/history/2026-11-21-asa-proton-research.md`; listed in AGENTS.md and README.md
- [✓] 2. GE-Proton headless without Steam: `proton run` direct, two env
  vars, no umu/pressure-vessel; Debian -> asa-proton, no middle image
- [✓] 3. Existing images reviewed: mschnitzer, ferment9348, ludix0, azixus,
  sknnr (web sources, not tested)
- [✓] 4. Performance/stability: no Wine-vs-Proton server benchmark exists;
  GE-Proton >= 10-10 uses NTSYNC by default; GE-Proton 11 hang reports
- [✓] 5. Shared install: every image uses per-server installs/prefixes;
  Proton upgrades its prefix itself -> per-container prefix required
- [✓] 6. Recommendation written: don't migrate; park item 14 with a trigger;
  item 9 can be unblocked. ROADMAP 14 points at the doc.
- [✓] 7. Maintainer decided (2026-11-21): item 14 parked with a trigger;
  item 9 unblocked (image size only: unused packages use no RAM). Goal for
  any later experiment is lower RAM per server.

---

## CI driven by one list of images, ROADMAP 16 (done 2026-11-21)

Must keep: dependents rebuild transitively (debian -> wine, asa, fluxer-aio;
wine -> asa); monthly schedule = everything non-opt-in; tag = everything
non-opt-in; Fedora opt-in (built only when named or its own files change);
workflow/CI-file change = everything non-opt-in; `*.md`-only change = none;
`[skip ci]`; keep-`:previous` + date/`sha-` tags (Debian `trixie-` prefix);
a fluxer-aio change rebuilds fluxer-aio (release watch relies on it).

- [✓] 1. `.github/images.json` (name, context, image, tag prefix, parent,
  opt-in) — JSON so the planner needs only the Python stdlib
- [✓] 2. `.github/scripts/plan-builds.py`: push (git diff before..after,
  transitive dependents), schedule/tag (all non-opt-in), manual (named images
  + dependents, or `all`); outputs one matrix per dependency level; run
  summary; checks the Retag workflow lists every image
- [✓] 3. `.github/actions/build-image` composite action (keep :previous,
  build, push latest/date/sha tags) so the steps exist once
- [✓] 4. Rewrite `build-images.yml`: plan job + build jobs per level (matrix,
  fail-fast off); manual inputs `images` (default `all`) + `dry_run`
  replace `fluxer_only` / `build_fedora`
- [✓] 5. Local tests: planner vs today's behaviour for every trigger type;
  YAML parse; re-read `if:`/`needs`
  - Done 2026-11-21: planner 23/23 vs old behaviour (push per image,
    transitive dependents, md/docs/templates ignored, CI-file changes = all,
    Fedora opt-in, new branch, tag, schedule, manual by entry or Docker Hub
    name, unknown name = error) + a real git diff; levels debian -> wine &
    fluxer-aio (parallel) -> asa. Workflow, action, images.json parse.
- [✓] 6. Docs: AGENTS/README CI, operations.md section 2, CLAUDE guardrail,
  HISTORY; ROADMAP 16 -> history
- [✓] 7. Rollout: commit `[skip ci]`; manual dry run (plan matches); real
  run for fluxer-aio only (CI green)
  - Done 2026-11-21: committed 3596ce6 [skip ci]; dry run 44900714021 (plan
    job only; plan = debian, wine, fluxer-aio, asa; fedora opt-in; no Retag
    warning); real run 44900748621 images=fluxer-aio GREEN: level 0 empty,
    level 1 built fluxer-aio (self-test passed), level 2 skipped; Docker Hub:
    previous = old latest, new latest/2026-11-21/sha-3596ce6. Cosmetic:
    skipped level jobs show the literal name "build ${{ matrix.name }}".

## fluxer-aio backup -> upgrade -> verify -> clean up, ROADMAP 17 (done 2026-11-21)

Decisions and validation design: ROADMAP item 17 (2026-11-21). Then merge
PR #1 as its first real test.

- [✓] 0. Postgres 18.2 on the converted server (2026-11-21) -> client 18; verification limit 10 min (maintainer: "long, but keep 10 for now").
  (`docker exec <pg-container> psql -U postgres -tAc "SHOW server_version;"`);
  confirm the 10-minute verification limit.
- [✓] 1. Image: pinned `postgresql-client-<major>` (PostgreSQL apt repo, keyring
  checked), image records its Fluxer release (`/etc/fluxer-aio/RELEASE`)
- [✓] 2. `fluxer-aio-backup`: pg_dump -Fc + secrets.env -> `/data/backups/<date>_<old>-to-<new>/`,
  validate (list + full read), SHA-256, `verified` marker; manual use too
- [✓] 3. Init: detect update, run backup, fail-closed; re-check kept backups'
  SHA-256 every start (mark `corrupt`, never delete)
- [✓] 4. Verify step: wait for health, then record release + prune (verified
  only, keep 3, never while newest unverified); time limit
- [✓] 5. Stubbed simulations (update/no-update/first start, backup fail,
  corrupt archive, bit-rot on a kept backup, retention edge cases)
  - Done 2026-11-21 (Windows Git Bash, stub pg_dump/pg_restore, real
    sha256): backup/retention/verify 35/35 PASS; init update section 15/15
    PASS (first start, same release, update, restart while unverified,
    backup failure = exit 1 + no config + release not pending, retry).
- [✓] 6. Docs: fluxer-aio README (backups, restore), docs/operations.md,
  audit, HISTORY; CI build green
  - Docs done 2026-11-21 (README Backups + restore steps, operations.md
    sections 3/4c/5/7, template overview, audit, HISTORY; selftest checks
    pg_dump/pg_restore). Pushed without [skip ci]: CI builds fluxer-aio.
  - CI run 44897925649 GREEN (5b7582a): self-test passed, pg_dump 18.7 linked.
- [✓] 7. Live test on Unraid: (a) force update to 5b7582a = first start, no
  backup, release recorded when healthy; (b) merge PR #1, force update =
  backup + verify + prune in the log. Confirmed via read-only access.
  - (a) PASSED 2026-11-21 (verified on Unraid via read-only access): started
    11:15:21 UTC, "first start on fluxer-release@2026.1118.90548: no backup
    needed", recorded as last good at 11:15:52, healthy; state dir 0700 root.
    Cosmetic: doubled [update-verify] prefix, fixed in the script ([skip ci];
    ships with the PR #1 merge build).
  - PR #1 refreshed by release-watch run 44898370151 onto current main:
    now 2026.1118.90548 -> 2026.1120.164141 (5 digests, env unchanged,
    Meilisearch unchanged), test build + self-test passed, MERGEABLE/CLEAN.
  - (b) PASSED 2026-11-21 (verified on Unraid via read-only access): PR #1
    merged (7f754be, build 44899106059 green); force update -> restart
    11:30:00 UTC; before Fluxer started: checksum check, "update
    ...90548 -> ...2026.1120.164141: backing up", backup verified (42871 B;
    dump, secrets.env, SHA256SUMS, INFO, STATUS, all 0600 root); healthy;
    11:30:31 recorded as last good, pending-backup cleared; single log prefix.

## Monthly scheduled rebuild (done 2026-11-21)

Maintainer decision: rebuild **all** images monthly when Debian updates
(debian -> wine -> asa + fluxer-aio; Fedora stays opt-in), since rollback is
easy (`:previous`, date/sha tags, Retag workflow). Small piece of ROADMAP
item 16; the list-driven redesign stays open there.

- [✓] 1. Monthly `schedule` (cron `23 4 2 * *`) added to build-images.yml
  - YAML parsed; `if:` conditions evaluated for event=schedule: debian,
    wine, asa, fluxer-aio (each with keep-:previous) RUN, Fedora and change
    detection skipped. AGENTS/README CI text, ROADMAP 16, HISTORY updated.
- [✓] 2. Committed with `[skip ci]` (no immediate rebuild). First scheduled
  run: 2026-12-02 04:23 UTC. Optional: a manual run (same path) to test now.
- [✓] 3. Operator runbook for anyone (maintainer request, 2026-11-21):
  `docs/operations.md` (how builds happen, manual rebuild, updating on
  Unraid, rollback incl. "monthly rebuild moves latest forward again" + pin
  by tag, Fluxer release PRs, first-time setup, troubleshooting), linked
  from README, ASA + fluxer-aio READMEs. Rule added to AGENTS.md
  (Conventions + docs-alignment row). Links checked; no agent/tool names.

## Reformat Dockerfiles and scripts to the readability standard (done 2026-11-21)

Maintainer request: reformat every Dockerfile, `.sh`, `.bat`, `.ps1` (and the
extension-less fluxer-aio shell scripts / s6 `run` files) to their global
code-style standard: one statement per line, if/else instead of `&&`/`||`
chains where clearer, 4-space indent (repo currently mixes tabs/spaces, so
normalised to 4 spaces), long commands split one argument per line, commented
sections, Dockerfile package lists one per line and sorted, `&&` at the start
of continuation lines, LF for sh/Dockerfiles, CRLF for bat/ps1.
Scope rule (maintainer, 2026-11-21, also in their global CLAUDE.md): only
files we author ourselves; never vendored/upstream/extracted/generated or
re-downloadable files (e.g. fluxer-aio `upstream/env/*.env`, anything copied
out of Fluxer's images). Checked: every fluxer-aio file reformatted here was
written in this repo (commit b144c4a); `upstream/` untouched.
Rule: **behaviour must not change** (formatting and provably equivalent
rewrites only; ASA scripts run the live cluster).

- [✓] 1. Line endings: `.gitattributes` (sh/Dockerfile LF, bat/ps1 CRLF in the
  working tree, LF in git, so `git diff --check` keeps passing); docs note
  (CLAUDE.md "no .gitattributes" line, AGENTS/README root files)
  - Done 2026-11-21: renormalize changed nothing (all LF already); `.bat`
    gets CRLF when rewritten in step 4. CLAUDE.md also notes the code style.
- [✓] 2. Dockerfiles (debian, wine, fedora, asa, fluxer-aio) + an equivalence
  checker (instruction-by-instruction token comparison, package lists
  order-insensitive)
  - Done 2026-11-21: all 5 EQUIVALENT per the checker (scratchpad
    dfcheck.py; a tampered copy is caught); LF; fluxer-aio's ARG lines and
    release header kept for bump-release.py (10 ARGs + header found).
- [✓] 3. fluxer-aio scripts (`fluxer-aio-{env,init,healthcheck,selftest}`,
  8 s6 `run` files); `bash -n`; re-run the existing stubbed simulations
  - Done 2026-11-21 (simulated on Windows Git Bash, not in a container):
    init: old vs new transcript IDENTICAL over 8 scenarios; env: exported
    env byte-identical for all 5 services + both error paths; healthcheck:
    identical over 4 scenarios; run files: same statements (only multi-var
    `export` split, gateway `ulimit || echo` -> if). selftest: syntax only,
    real test = CI build (it runs inside the image build).
- [✓] 4. `scripts/` (`unraid-readonly.sh`, `docker-updater.sh`/`.bat`); re-run
  the read-only allowlist simulation
  - Done 2026-11-21: unraid-readonly.sh old vs new IDENTICAL over 33 cases
    (output, exit code, syslog audit; inspect template char-for-char).
    docker-updater.sh identical over 4 fake-docker scenarios.
    docker-updater.bat: the OLD file (LF) never worked in cmd.exe ("cannot
    find the batch label specified - buildpush" at the first call); the new
    CRLF file builds/pushes in order, honours BUILD_FEDORA, stops on the
    first failure (tested with a fake docker.exe). Only intended behaviour
    change of this task.
- [✓] 5. ASA scripts (`start.sh`, `start-server.sh`, `start-watchdog.sh`)
  - Done 2026-11-21 (simulated on Windows Git Bash with stubs, not on
    Unraid): start.sh old vs new IDENTICAL over 5 stop-handler scenarios
    (save ok / SaveWorld fails / no server / ignores DoExit / failing user
    script) + RCON_PORT fallback, with real SIGTERM; start-server.sh
    IDENTICAL over 6 scenarios incl. every Wine launch argument; watchdog
    same statements. Original quoting kept (unquoted vars stay unquoted).
- [✓] 6. audit.md rows (each image), HISTORY note
- [✓] 7. Maintainer chose B: `[skip ci]` commit (a1df1be) + fluxer_only build. Was: commit with a CI rebuild (verifies all Dockerfiles,
  publishes new images incl. ASA) or `[skip ci]` (images unchanged until the
  next real change)
- [✓] 7b. Local build scripts removed (maintainer, 2026-11-21): deleted
  `scripts/docker-updater.{sh,bat}`, VS Code build task; AGENTS/README/CLAUDE
  build docs and `DOCKERHUB_USER` guardrails rewritten (CI-only); ROADMAP
  item 16 + HISTORY updated; fedora audit note fixed.
- [✓] 7c. fluxer_only build of the reformatted fluxer-aio: run 44872615929
  GREEN 2026-11-21, self-test "all checks passed" (2 native modules). New
  `fluxer-aio:latest` published (formatting only; old one kept as
  `:previous`). Updating the container on Unraid is optional.
- [✗] 8. Not done (not needed: identical behaviour; the read-only script goes away at fluxer-aio step 10). Was: optional redeploy the reformatted `unraid-readonly.sh` to Unraid
  (same behaviour; only needed to keep the copy identical)

## Fluxer / Stoat: own Dockerfiles or templates only? (done 2026-11-18)

Research only, no code yet. Context: the repo is becoming a homelab
catalogue; a self-written bot (own image) will follow later.

- [✓] 1. Research how Fluxer and Stoat are self-hosted (2026-11-18, web sources only)
  - Both are multi-container stacks with official prebuilt images, shipped
    as Docker Compose: Stoat via `stoatchat/self-hosted` (generate_config.sh
    + compose); Fluxer via a per-release compose bundle (6 to ~25 services
    reported depending on version/source; also `rexctl`). Not verified hands-on.
- [✓] 2. Recommendation (given to the maintainer 2026-11-18)
  - No own Dockerfiles for either; single-container Unraid templates don't
    fit multi-service stacks. Proposed: `stacks/<name>/` with pinned compose +
    `.env.example` (Unraid Compose Manager), own images only for the bot.
- [✓] 3. Maintainer decided: Fluxer first (2026-11-18)
- [✓] 4. Fluxer: template vs wrapper image? (2026-11-18)
  - Read release bundle `fluxer-compose-2026.1118.90548.tar.gz` (scratchpad,
    not in repo): 20 services, 12 Fluxer images (`ghcr.io/fluxerapp/*`, digest
    pinned) + Caddy, Postgres 16, Valkey, NATS, Meilisearch, SeaweedFS, LiveKit;
    `.env.example` ~2.4k lines, ~17 generated secrets. Minimum with overrides
    (`rust-server`, `kv-postgres`, filesystem store, embedded worker) is still
    ~10 containers.
  - Ports: 80/443 (or edge on :8080 with `docker-compose.proxy.yml`), voice
    TCP 7881 + UDP 7882 direct (not via proxy). Proxy override uses `!override`
    (needs Compose >= 2.24).
  - Conclusion: one Unraid template can't deploy it; an all-in-one wrapper
    image would be ~10 processes under a supervisor, rebuilt per release:
    not worth it. Proposed: `stacks/fluxer/` for Unraid Compose Manager.
- [✓] 4a. Stoat size + reuse of maintainer's Caddy/Postgres/Redis (2026-11-18)
  - `stoatchat/self-hosted` compose (v0.16.5): 16 services; MongoDB,
    RabbitMQ, MinIO(silo), Valkey, Caddy, LiveKit (TCP 7881, UDP
    50000-50100) + 9 Stoat images. No Postgres use; Redis + Caddy reusable.
  - Fluxer: `FLUXER_POSTGRES_*` / `FLUXER_KV_URL` allow external Postgres and
    Redis, but compose `depends_on` names the bundled ones -> needs an
    override; Fluxer's own edge Caddy stays behind the maintainer's Caddy.
- [✓] 4b. All-in-one (AIO) image feasibility (2026-11-18)
  - ghcr image configs (release 2026.1118): api (Node 26), gateway (Erlang
    OTP 28 release), media-proxy (Rust + libvips/jemalloc, tini), fluxer-server
    (Rust) all on **Debian trixie**, same as our debian-base; static = Caddy on
    Alpine. Users 65532 / 10001. NATS, Meilisearch, SeaweedFS, LiveKit, Caddy
    are static binaries. -> AIO via multi-stage `COPY --from` + s6/supervisor
    is feasible; cost = per-release rebuilds + replicating compose env wiring.
- [✓] 4c. Shared Postgres: maintainer's is a Postgres + vector-extension image (2026-11-18)
  - Fluxer needs no extensions (bundled PG16 only preloads optional
    `pg_stat_statements`); connects via `FLUXER_POSTGRES_HOST/_PORT/_DATABASE/
    _USERNAME` or `FLUXER_POSTGRES_URL`. Bundled tuning: max_connections 150,
    shared_buffers 512MB. Postgres + VectorChord image is a
    superset; shareable with its own role/DB. Unknown: PG major, max_connections.
  - Maintainer plans (separate project) to replace that PG image with
    plain Postgres + vector extensions. Proposed: Fluxer starts on its bundled
    PG16, migrates to the shared PG later via pg_dump/pg_restore.
  - Maintainer's server runs Postgres 18 with VectorChord/pgvector
    (PG 18). Fluxer bundles 16 -> Fluxer on 18 untested (likely fine; dump
    16 -> restore 18 is the supported direction). Still to get: max_connections,
    connections in use.
- [✓] 4d. Scope of a Fluxer-only AIO (external Caddy/Redis/Postgres) (2026-11-18)
  - Edge Caddyfile is internal path routing (`/api`, `/gateway`, `/media`,
    `/livekit`, `/admin`, static assets, app-proxy fallback, `/_health`);
    a small internal Caddy (no TLS) is still needed as the router and replaces
    `fluxer-static`'s own Caddy. Every service port is configurable
    (`FLUXER_API_PORT`, `_GATEWAY_PORT`, `_MEDIA_PROXY_PORT`, `_ADMIN_PORT`,
    `_APP_PROXY_PORT`, `FLUXER_SERVER_<SVC>__FLUXER_SVC_PORT`), so services
    can share one network namespace without clashing on 8080.
  - Proposed AIO contents: internal router Caddy, api (+embedded worker),
    gateway, media-proxy, fluxer-server (Rust), static files, NATS,
    Meilisearch, LiveKit; uploads on filesystem store (no SeaweedFS).
- [✓] 4e. Postgres connection budget (2026-11-18)
  - Maintainer's Postgres: default max_connections, well under half used.
  - Fluxer pool maxima: api 25, worker 25, users 20, messages 20 (~90).
    -> AIO defaults lowered for homelab scale (proposal: api 10, worker 5,
    users 5, messages 5 = 25) so no PG restart is needed.
  - Networks (2026-11-18): the maintainer's Caddy and Redis are on the
    default `bridge`, Postgres on `host` -> fluxer-aio on bridge, reach
    Postgres and Redis via the host IP; Redis DB index 1 (keep other apps on 0).
- [✓] 4f. Read-only Unraid access for the build: approved by maintainer (2026-11-18)
  - Dedicated SSH key from this PC, `restrict,command=` forced to an
    allowlist script (`scripts/unraid-readonly.sh`, in repo): docker ps,
    docker logs --tail, filtered inspect (no env), ls under fluxer appdata.
    No docker group / socket proxy (root-equivalent / leaks env).
    Revoke after the build. Optional read-only PG role on `fluxer` DB.
  - Becomes step 1 of the fluxer-aio plan; CLAUDE.md "no Unraid access"
    updated when the key is installed.
- [✓] 5. Maintainer decisions (2026-11-18): fluxer-aio scope approved; skip
  the Compose test run; voice + text required, screen share optional (same
  LiveKit ports, no extra server config found).

## Rename repo to `carl-homelab-dockers` (done 2026-11-18)

Repo widened from ASA-only to the maintainer's homelab images. Docker Hub
image names do not change; no container needs recreating.

- [✓] 1. GitHub rename (maintainer)
  - Done 2026-11-18: https://github.com/Caaarrrlll/carl-homelab-dockers
- [✓] 2. Repo edits — touched: README.md, AGENTS.md, HISTORY.md,
  templates/asa-wine.xml, images/{systems/debian-base,systems/wine-base,games/asa-docker}/{Dockerfile,audit.md}
  - Old name → new in labels, template URLs, audit "Source repo" rows.
  - README/AGENTS intro: homelab monorepo, ASA chain is the current content.
- [✓] 3. Verify, commit with `[skip ci]`, set remote, push
  - `git diff --check` clean; `templates/asa-wine.xml` parses; old name only
    left in historical rows / rename notes. Commit: see `git log` (rename commit).
- [✓] 4. Local move (maintainer): close VS Code, rename
  the local `carl-gaming-dockers` folder → `carl-homelab-dockers`, and copy
  Claude's per-project memory folder to the new project path
  - Confirmed 2026-11-18: repo opens from the new path; memory dir present.
- [✗] 5. Unraid live templates: dropped. Maintainer moved their live
  templates out of this repo; templates here are now bare, generic copies.
- [✓] 5a. Bare templates, no server-specific references — touched:
  templates/asa-wine.xml, templates/my-Caddy.xml → templates/caddy.xml,
  README.md, AGENTS.md, CLAUDE.md, images/games/asa-docker/{README,audit}.md, HISTORY.md
  - Archives / dated change-log rows left as historical record.
- [✓] 5b. Verify, commit `[skip ci]`, push
  - Verified: `git diff --check` clean; both templates parse; grep of
    templates and current docs finds no hostnames/shares/real paths/secrets.
  - Committed and pushed as d862852; `main` matches `origin/main`.
- [✓] 6. Close: moved this section to `RATE_LIMIT_TRACKER_HISTORY.md`

## ROADMAP item 15, GameAnalytics log clutter (done 2026-11-18)

Every server logs `SQLITE3 FINALIZE ERROR: database disk image is malformed`
and `Database too large. Event has been blocked.` every ~8 s. Plan: a
per-container `--tmpfs` over the GameAnalytics folder (details in ROADMAP
item 15).

[✓] Record findings + fix plan in ROADMAP item 15 (2026-11-18)
[✓] Locate the GameAnalytics database on the shared install (2026-11-18)
    - host: `<serverfiles>/WINE64/drive_c/users/steam/AppData/Local/GameAnalytics/<game-key>/ga.sqlite3` (6.7 MB, last written 2026-11-18 00:10; folder created 2026-05-19); the only GA file on the install
    - container path to mount over: `/serverdata/serverfiles/WINE64/drive_c/users/steam/AppData/Local/GameAnalytics`
    - found via `find … > <share>/ASA/ga-find.txt` (SSH to the server was off; appdata isn't shared)
[✓] Add the GameAnalytics `--tmpfs` to Extra Parameters (2026-11-18)
    - `templates/asa-wine.xml`: ExtraParams + Overview; `--tmpfs /serverdata/serverfiles/WINE64/drive_c/users/steam/AppData/Local/GameAnalytics:rw,size=64m,mode=1777`
    - `<share>/ASA/align-asa-templates.sh`: `EXTRA=` + header comment
    - new `<share>/ASA/asa-rollout.sh` (outside the repo): stop all (save) → move GA folder aside → align `APPLY=1` → `update_container` one at a time, wait for `---Start Server---`, check tmpfs; dry run by default
    - ASA `README.md` (Resource limits), `audit.md` (snapshot + row), `HISTORY.md` (2026-11-18)
[✓] Verify locally (2026-11-18, simulated, not tested on Unraid)
    - template XML parses; both scripts `bash -n` OK (copies on the share have LF endings)
    - rollout dry run + `APPLY=1` with a stub `docker` / `update_container` and 13 synthetic templates: all stopped with save, GA folder moved aside, all 13 templates got the tmpfs, recreated in order (Astraeos first), summary running=true tmpfs=yes; failure path stops cleanly (tested by accident with a missing template folder)
    - align re-run changes 0 lines (idempotent); `git diff --check` clean
    - the redacted exports are gone from the share (deleted by the maintainer), so the dry run used templates generated from `templates/asa-wine.xml`
[✓] Maintainer rollout on Unraid (2026-11-18 ~07:30)
    - dry run done 2026-11-18 07:26: 13 containers, Astraeos first, `update_container` found, GA folder now 12 MB; only LostColony + Ragnarok running
    - script fixed after the dry run: it would have started all 13; now it restarts only the servers that were running (`START_ALL=1` to start all); re-tested with stubs for both `update_container` behaviours
    - `APPLY=1` run done; Lost Colony restarted cleanly (90 s full startup, 15.15 GB, all mods valid, fresh GA database)
[✓] Verify live (2026-11-18): each container has its own tmpfs GA folder (`df -h` shows `tmpfs`; different `ga.sqlite3` per server; host folder stays empty), and no `GameAnalytics` malformed / `db_too_large` lines in the logs; then move item 15 to `ROADMAP_HISTORY.md` and this section to the tracker history
    - result: LostColony + Ragnarok `df -h` = `tmpfs 64M`, own `ga.sqlite3` (07:34 / 07:35), host folder empty, no malformed / `db_too_large` lines
[✓] Clean boundary: item 15 moved to `ROADMAP_HISTORY.md`, this section to the tracker history


## Agent tracking setup (done 2026-11-18)

Task: adopt the tracker + history-archive setup from the sibling
`angular-template` project, to keep agent context lean.

[✓] Added `RATE_LIMIT_TRACKER.md`, `RATE_LIMIT_TRACKER_HISTORY.md`, `ROADMAP_HISTORY.md`
[✓] AGENTS.md: "Related instructions" reading order, archive rule, "Rate Limit Tracker (mandatory)", "Verification" table, updated doc-alignment rows
[✓] ROADMAP.md: lean header + "Standing policy" block; completed items moved to `ROADMAP_HISTORY.md`
[✓] Root README layout updated; `git diff --check` clean

## ASA cleanup, cluster template alignment and rollout (2026-11-17 → 2026-11-18)

Reconstructed after the fact (the tracker didn't exist yet); details are in
`HISTORY.md` (2026-11-17 entry), the audits and `ROADMAP_HISTORY.md`.

[✓] Validated the pending changes (`GB_FORCE_RESTART`, `ulimit`, CI `no-cache`) and fixed the stray `-${GB_FORCE_RESTART}` argument
[✓] Image work: per-map logs (`LOG_PREFIX`, verified `-LOG=` on ASA first), quoted launch arguments, Unraid-style permissions, save on stop over RCON (`gorcon/rcon-cli`, pinned), `AUTOSAVE_MINUTES` / `RCON_PORT`, small script fixes
    - commits `6b930a6` (rework) and `beb0b6b` (stop-handler fix after the first live stop test made no save)
[✓] CI: rollback tags (date / `sha-` / `previous`), Retag image workflow, Fedora opt-in locally, `**/*.md` excluded from rebuilds
[✓] Docs: ROADMAP (risk-rated), AGENTS alignment checklist, READMEs, audits, HISTORY, housekeeping
[✓] Unraid: 26 dead templates removed; 13 ASA templates aligned via `align-asa-templates.sh` (Gen1 port bug, NTSYNC + `--shm-size` + `--stop-timeout` everywhere, stale vars, mods per `Mods.txt`); `templates/asa-wine.xml` made the cluster standard
[✓] Live verification (maintainer, 2026-11-17/18): new image on all 13, per-map logs no longer overlap, NTSYNC, swap, save on stop, cluster up and joinable
    - open follow-ups moved to `docs/housekeeping.md` (item 8 autosave check, item 6 idle crashes)
