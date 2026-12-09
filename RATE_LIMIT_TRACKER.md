# Rate Limit Tracker

Live checklist only. Completed tasks are moved to `RATE_LIMIT_TRACKER_HISTORY.md`.

**Maintenance rule:** when a task is confirmed complete, move its checklist
section to `RATE_LIMIT_TRACKER_HISTORY.md` (and its finished `ROADMAP.md` item
to `ROADMAP_HISTORY.md`) as part of the clean boundary. Don't let completed
sections pile up here.

Legend: `[ ]` pending · `[•]` in progress (list the files it touches) · `[✓]`
done and verified · `[✗]` dropped (say why) · `[⏳]` waiting on the maintainer
(live Unraid action or decision).

## Active task — add the Note Taker template (2026-12-02)

From a handover by the note-taker session. Source of truth:
`deploy/unraid/note-taker.xml` in `Caaarrrlll/note-taker` (`master`, commit `8946631`).

- [✓] 1. Add `templates/note-taker.xml`: copied as is, only the header comment adapted
  - body checked identical to note-taker `origin/master` (diff without the comment)
- [✓] 2. Listed in `README.md` and `AGENTS.md` (`templates/`); 0.3.0 caveat in AGENTS.md
- [✓] 3. Verified 2026-12-02: XML parses (7 configs); grep for server-specific
  values found none; `git diff --check` clean; LF endings. Not tested on Unraid.
- [⏳] 4. Maintainer: commit when ready (doc/template-only, `[skip ci]`)

## Active task — ROADMAP 24 + 25: ASA log filter toggle + stop fix (2026-12-09)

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
- [•] 4f. Fourth fix: wait loop uses builtin `read -t 1` (no processes after
  DoExit); simulated OK; committed locally, push needs the maintainer's OK
- [⏳] 4g. Maintainer: Force Update Lost Colony, confirm digest, start, stop:
  log ends with `---Server stopped---`, exit 143. If still 137: accept it
- [ ] 5. Close 24 + 25 (ROADMAP_HISTORY, audit hash), live template note

## Active task — ROADMAP 26: fluxer-aio → official Fluxer image (2026-12-01)

Plan: `docs/fluxer-official-migration.md`. fluxer-aio is off and unused.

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
- [•] 6. Steps 3-5 on Unraid (maintainer): prepare, first start, tests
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
- [ ] 7. Step 6: retire fluxer-aio in the repo (after a week)
- [⏳] 8. Step 7: clean up on Unraid (maintainer, separately confirmed),
  then rename the database `fluxer2` -> `fluxer` and update the URL

## Active task — ROADMAP 22: SteamCMD "state is 0x6" investigation (2026-11-26)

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
- [ ] 4. Implement in `start-server.sh` (+ audit, README, operations.md); CI
- [⏳] 5. Maintainer: test the new image on the test container
- [⏳] 6. ON HOLD (maintainer, 2026-12-01). Migration (after the fix is
  live): move all ASA templates from
  `<live-install>` to the final folder name and drop `-new`
  - stop all ASA servers first; the live saves have moved on since the copy,
    so either **rename** the live folder (after removing the test copy) or
    re-sync live -> final with `rsync -a` before switching; never switch
    the servers onto the test copy as-is (progress since the copy is lost)
  - update every template's serverfiles path; start one at a time

## Active task — build `caaarrrlll/fluxer-aio` (2026-11-18)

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
- [⏳] 12. DEFERRED (2026-11-28): fluxer-aio switched off again (not in use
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
