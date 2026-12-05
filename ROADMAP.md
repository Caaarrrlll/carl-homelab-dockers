# Roadmap

Live roadmap: open and planned work only. Completed items are moved to
`ROADMAP_HISTORY.md`.

**Maintenance rule:** when an item is confirmed complete, move it to
`ROADMAP_HISTORY.md` (one short entry) and record the fix in the relevant
`audit.md` and, if significant, `HISTORY.md`. Do it as part of the task's
clean boundary (see `RATE_LIMIT_TRACKER.md`), not later. Item numbers are
stable and never reused; gaps are completed items.

This file holds **code or doc changes still to make**. Checks to run on the
live server go in `docs/housekeeping.md`.

## Standing policy

Applies to every item below and to new work.

### Risk legend

Each item has a **Risk** rating: the chance that making the change breaks a
running container or the game data.

| Risk | Meaning | How to roll out |
|---|---|---|
| 🟢 Low | Docs, metadata, or a change that can't affect the running server. | Normal push. |
| 🟡 Medium | Changes start-up or runtime behaviour, but failures are visible and easy to revert. | Push when you can watch one container start; check the log; pin the template to a dated/`sha-` tag to roll back. |
| 🔴 High | Can stop servers from starting, lose progress, or corrupt the shared install. | Test on a single non-cluster container first, and only when you're home. Never during a pending ASA update. |

### Design constraint: shared server files

**Confirmed setup:** all servers (one per map in the cluster) run from the
**same** `/serverdata/serverfiles` install. This is deliberate: ASA is large,
and one shared install means one download per game update. Changes must keep
this working. Today every container start runs
`steamcmd +app_update` against that install. If one container restarts while
others are running, and an ASA update is out, SteamCMD rewrites files that the
running servers are using, which can corrupt the install. **Any automatic
restart must therefore never trigger an update.**

The same sharing also means the servers share:

- `ShooterGame/Saved/Logs/`: solved by per-server `LOG_PREFIX` log names
  (done 2026-11-17).
- `ShooterGame/Saved/Config/WindowsServer/*.ini`: one `GameUserSettings.ini` /
  `Game.ini` for every map; per-server differences must be command-line
  flags.
- The Wine prefix `serverfiles/WINE64`: each container runs its own
  `wineserver` on the same prefix. That's fine for reads, but registry writes
  at first-run or after a Wine upgrade can race.

## High priority

### 26. fluxer-aio: upstream dropped the Compose bundle, switch to the official image (decide)
**Status: ⏳ DECISION (added 2026-12-01).** The weekly Fluxer release watch
failed on 2026-11-30: `https://docs.fluxer.com/compose/latest` now returns
HTTP 410 with "Fluxer no longer publishes a Docker Compose bundle. Fluxer now
runs in one container." The last bundle release was 2026.1124.80040; the old
layout "gets no more releases, and that includes security fixes", so
fluxer-aio is frozen at its current Fluxer version. The watch fails every
Monday until this is resolved.
**Risk: 🟢 Low** while fluxer-aio is unused (maintainer: switched off, not in
use yet); **🟡 Medium** for the move itself (data import, new template).

What replaced it (Fluxer docs, read 2026-12-01: operator/moving, docker,
how-it-works, upgrades, requirements):

- Official image `ghcr.io/fluxerapp/fluxer:<version>` (date versions, e.g.
  2026.1201.31153; release tag `fluxer-release@<version>`; newest via
  `https://github.com/fluxerapp/fluxer/releases/latest/download/compose.yaml`
  and `fluxer.env`). amd64 **and arm64**. Runs as UID 65532; health check
  `fluxerd health`; `GET /_health`.
- One supervisor (`fluxerd`) runs API, gateway, media proxy, the Rust
  services, LiveKit, Meilisearch, NATS and Caddy: what fluxer-aio does with
  s6. PostgreSQL 17 is bundled, or `FLUXER_POSTGRES_URL` for an external one
  (14+). **No Redis/Valkey needed** (cache in PostgreSQL; `FLUXER_KV_URL`
  optional). Uploads on the filesystem. Behind our own proxy:
  `FLUXER_EDGE_MODE=proxy`, plain HTTP on 8080. Data in `/var/lib/fluxer`
  (`secrets.env`, `modes.env`, `VERSION`, backups). Built-in backups
  (`FLUXER_BACKUP_*`). No `rexctl` needed.

**Plan written 2026-12-01:**
[`docs/fluxer-official-migration.md`](docs/fluxer-official-migration.md)
(steps, decisions, rollback). Summary below.

Proposed plan (after the maintainer decides):

1. Stop the release watch failing: disable its schedule (or the workflow)
   until step 5.
2. Write `templates/fluxer.xml` for the official image (proxy mode,
   external PostgreSQL, data path, voice ports 7881/tcp + 7882/udp, the
   settings fluxer-aio's template has), with a README section or docs page
   for setup, backups, updates and rollback (agent-agnostic steps).
3. Data: fluxer-aio is not in use, so either start fresh, or import the
   existing database and `secrets.env` (Fluxer's manual import path; check
   it accepts fluxer-aio's layout: external Postgres, files under `/data`).
   Keep the old data until the new instance is confirmed.
4. Retire `images/apps/fluxer-aio`: remove it from `.github/images.json`
   and the Retag list, delete the release watch, move the image folder's
   docs to `docs/history/`, update AGENTS/README/HISTORY; leave the Docker
   Hub tags in place for rollback.
5. Follow-ups: ROADMAP 19/20/21 (federation, RAM, Pi move: arm64 is now
   native), 23 part 3 (re-check outside contacts, e.g. the opt-in update
   check `FLUXER_UPDATE_CHECK`), tracker step 12 (backup retention, now
   Fluxer's own backups), `docs/shared-postgres.md`.


### 1. A crashed server leaves the container "running" (watchdog, done safely)
**Status: ⏸️ PARKED (2026-11-17).** Needs proper planning before any code is
written; that will happen at a later date. Do **not** implement the design
below as-is. Treat it as a starting point for that planning session. Until
then, crashed servers are restarted by hand.

**Risk: 🔴 High.** This changes the core start/stop loop; a mistake means
restart loops or servers that never come up.

`start-server.sh` starts `wine ArkAscendedServer.exe &`, then runs
`tail -F <LOG_PREFIX>-ShooterGame.log` in the foreground. If the server process dies (for
example the idle crashes on Astraeos / Lost Colony), `tail` keeps running, so
the container stays up with no server inside it. `start-watchdog.sh` exists
but is commented out, and simply re-enabling it plus a Docker restart policy
would be **unsafe**: the container would restart, run SteamCMD, and could
update the shared install under the other running servers (see the design
constraint above).

Proposed design: restart **inside** the container, never update:

1. Split `start-server.sh` into a one-time *update/prepare* phase (SteamCMD,
   Wine prefix) and a *run* phase (launch `ArkAscendedServer.exe`).
2. Supervise the server PID with a loop: if it exits unexpectedly, wait
   (for example 60 s), then relaunch **only the run phase**. SteamCMD never
   runs on an automatic restart.
3. Add `AUTO_RESTART` (`0`/`1`, default `0`) and a crash limit (for example
   `AUTO_RESTART_MAX=3` within an hour), after which the container stops
   retrying and logs a clear message, so a broken update can't loop forever.
4. Updates stay deliberate: they only happen when you restart the container
   yourself (all servers, ideally one at a time after stopping the others).
5. Optional extra guard: an `UPDATE_ON_START` flag (`true`/`false`) so
   containers that share an install can be set so only one "primary" server
   ever runs SteamCMD.
6. Optional extra guard: take a lock file (`flock` on
   `serverfiles/.update.lock`) around SteamCMD, so two containers started at
   the same time don't update simultaneously. This doesn't protect servers
   that are already running; that's what points 2–5 are for.

Directly relevant to housekeeping item 6: while this is parked, an idle crash
needs a manual restart.

### 18. Coordinated game update for all ASA servers (explore)
**Status: 🔭 PLANNING ONLY (added 2026-11-21, maintainer idea). Do not
implement yet** (maintainer, 2026-11-21). Plan together with item 1: the
watchdog never updates, so this is the deliberate update path that makes
that safe.

**Intended behaviour (maintainer, 2026-11-21):** when an update is detected,
warn players on **all** servers; after a grace period (**15 minutes** for
now), shut **all** servers down; update **one**; then restart the rest.
**Risk: 🟡 Medium** for detect-and-notify only; **🔴 High** once it stops
and restarts servers by itself.

Today a game update means stopping every server by hand, restarting one so
SteamCMD updates the shared install, then starting the rest one at a time.
Goal: one trigger (manual, or automatic when an update is out) does that
sequence safely.

Starting point for the planning session:

1. **Where it runs:** on the Unraid host (a User Script), not in a container.
   Containers can't stop each other without the Docker socket, and giving
   them the socket is not acceptable. The script itself goes in `scripts/`,
   with the same sequence written as manual steps in the ASA README.
2. **Detect:** compare the public build ID of app `2430930`
   (`steamcmd +app_info_update 1 +app_info_print 2430930`, run inside one
   container) with `buildid` in the install's `appmanifest_2430930.acf`.
   Detection alone is safe and could start as a notification only.
3. **Warn players:** RCON `ServerChat` / broadcast in every container
   (`docker exec <c> rcon ...`; RCON stays unmapped), then wait the grace
   period (15 min for now, a setting), with reminders during it (e.g. at
   15, 5 and 1 minute).
4. **Stop all** ASA containers (`docker stop -t 60`; the stop handler saves
   each world). Never continue while any server is still running.
5. **Update once:** start one "primary" container (or a one-off SteamCMD
   run) and wait until the update is done and the server is up.
6. **Start the rest one at a time**, each only after the previous one logs
   that it is up.
7. **Guards:** a lock file so two runs can't overlap; abort and notify on any
   failure instead of retrying; never run during a pending manual action.

**Planning notes (2026-11-21):**

- **No image change is needed** for the basic flow; it is one host-side
  script using what the image already has:

  | Step | How | Change |
  |---|---|---|
  | Detect | `docker exec` into one running container, run its SteamCMD (`+login anonymous +app_info_update 1 +app_info_print 2430930`), read the public `buildid`; compare with `buildid` in `serverfiles/steamapps/appmanifest_2430930.acf`. Reads app info only, touches no server files. | Host script |
  | Warn | `docker exec <c> rcon ... "ServerChat ..."` in every container (`rcon` and the admin password are already inside). | Host script |
  | Wait, stop all | Grace period, then `docker stop -t 60` each; the existing stop handler saves. | None |
  | Update one | Start one container; it already runs SteamCMD on every start. | None |
  | Start the rest | One at a time, each after the previous one's log shows it is up (they run SteamCMD too, with nothing left to update). | Host script |

- **Repo changes when implemented:** a new `scripts/asa-update.sh` (name
  open), plus the same sequence as manual steps in the ASA README and
  `docs/operations.md`. No Dockerfile or `start-server.sh` change.
- **Optional image changes** to decide in planning: an RCON broadcast helper
  inside the image (so the host script never handles the admin password);
  `UPDATE_ON_START=false` for non-primary servers (item 1, point 5).
- **Watchdog interplay:** independent. `docker stop` ends the whole
  container, including an in-container watchdog, so it can't restart a server
  the update script is stopping. The script only skips containers that are
  already stopped or restarting.
- **Detection catch:** SteamCMD can print stale cached app info; force a
  refresh (`app_info_update 1`, or clear `appcache/`) before trusting the
  build ID.

Open questions: how to tell "server is up" reliably from the log; whether
non-primary containers should skip SteamCMD (item 1, point 5); schedule vs
manual trigger; the grace period and reminder times as settings.

### 22. ASA: recover from SteamCMD "state is 0x6" update failures (investigate)
**Status: 🔭 INVESTIGATE (added 2026-11-26, maintainer).** Investigation
first; no code until the tests below say what the fix is.
**Risk: 🟡 Medium** (changes the start-up update path; test on one container
first).

**Symptom (seen on the live cluster):** at container start, SteamCMD ends
with `Error! App '2430930' state is 0x6 after update job.` and the update is
not installed. `start-server.sh` does not check SteamCMD's result
(`+app_update` around line 100), so it then starts ARK on the old files.
**Confirmed by the maintainer (2026-11-26):** the server boots and runs
normally, just on the old game version, so the failure is easy to miss
(players with an updated game will likely not be able to join).
**Manual fix today:** stop the container, delete the `steamapps` folder in
the shared server files, start the container again; the update then
installs.

Investigation (on one non-cluster container with its own copy of the server
files, or during a planned update window with all servers stopped):

1. **Detect:** confirm SteamCMD's exit code on this error (it may still be
   0), so decide between the exit code and matching the log line
   (`Error! App '<id>' state is 0x`). Note which other states appear.
2. **Smallest fix:** find the least that has to go for the retry to work,
   testing in this order and recording the result of each:
   1. remove only `steamapps/downloading/`;
   2. remove only `steamapps/appmanifest_2430930.acf`;
   3. remove both;
   4. **rename** the whole `steamapps` folder (e.g. `steamapps.bad-<date>`)
      instead of deleting it;
   5. delete the whole folder (today's manual fix, for comparison).
   For each: does the retry succeed, does it re-download everything or only
   the changed files (time, data), and does the server start and join.
   **Results so far (test copy, maintainer):**
   - 2026-11-26, option 3 (remove `steamapps/appmanifest_2430930.acf` and
     `steamapps/downloading/`): the next start **started an update**:
     SteamCMD first verified the whole install (`Update state (0x5)
     verifying install`, 12.3 GB), then began downloading (`0x61`).
     Outcome (`Success!` or `0x6` again, how much was downloaded, server on
     the new version) still to be recorded; the run was in progress.
   - `steamapps/` holds only the manifest, `downloading/` and `temp/`. So
     removing specific files and removing the whole folder are practically
     the same: both drop the manifest, and without it SteamCMD verifies all
     ~12 GB before downloading. Targeted deletes are **not** a real win.
   - The maintainer's manual fix (delete the whole `steamapps` folder) has
     **never failed** in the past.

   **Simplified plan (2026-11-26):** skip options 2, 3 and 5. The only test
   still worth doing is option 1 (remove only `downloading/`, keep the
   manifest), because keeping the manifest might skip the full verify.
   Otherwise go with option 4: **rename** `steamapps` (cheap, keeps evidence
   and a way back), retry `app_update` once, and delete the renamed folder
   after the next good start.
3. **Rename vs delete:** prefer renaming (keeps evidence, and a way back);
   decide when the renamed copy is cleaned up (e.g. after the next good
   start) so it doesn't fill the disk.

**Live occurrence (2026-12-05):** the error hit the live install again
(Lost Colony started on ARK 98.23, all other servers stopped). Decision:
the fix is **remove/rename `steamapps` + retry**, based on the maintainer's
manual fix, which has always worked; renaming instead of deleting keeps the
folder for finding the cause (its
`appmanifest_2430930.acf`: `StateFlags`, `buildid`, `UpdateResult`,
`BytesToDownload`; and what is in `downloading/`).

**Evidence from the broken `steamapps` (2026-12-05, before any fix):**
`appmanifest_2430930.acf` has `StateFlags 6`, `UpdateResult 6`,
`buildid 26918547` and `TargetBuildID 27074209` (so a game update is out),
`BytesToDownload 0`, `BytesDownloaded 0`, and `LastUpdated` 2026-11-26
05:47 UTC (the last good install). `downloading/2430930` and
`temp/2430930` are **empty** (created 2026-12-03 and again 2026-12-05 by
failed attempts). So SteamCMD gives up **before it downloads anything**:
this is not an interrupted download. Every attempt since the update came
out fails the same way. Next cheap test (no 12 GB re-verify): move
SteamCMD's own cache aside (`<steamcmd folder>/appcache`) and start one
server; if that fixes it, the cause is SteamCMD's stale cached app info,
and the automatic fix should clear that cache first and only rename
`steamapps` if the retry still fails.

**2026-12-05 outcome:** after the evidence above was captured, the
maintainer **deleted** `steamapps` (manual fix), so the appcache test
wasn't possible this time. **At the next `0x6`, in this order:**
1. Stop the server (all ASA servers stopped).
2. Save the evidence: `cat steamapps/appmanifest_2430930.acf`,
   `ls -laR steamapps/downloading steamapps/temp`.
3. Test SteamCMD's cache first: `mv <steamcmd folder>/appcache
   <steamcmd folder>/appcache.bad-<date>`, start the server, check for
   `Success!` and a newer `ARK Version`.
4. Only if it still fails: rename (not delete) `steamapps`, start again.
5. Record the result here; it decides the order of the automatic fix.

Earlier guess (before the evidence above): state `0x6` = "update
required" + "fully installed" with an update job that never starts
(`progress 0/0`), which usually means a stale or half-written manifest or
download state left by an interrupted update (a server stopped or killed
while SteamCMD was still running, or two containers running SteamCMD on the
shared install at the same time). Prevention: updates only with all servers
stopped (item 18), never two SteamCMD runs at once (lock, item 1 point 6),
no force-kills (item 25).

Implementation design (in `start-server.sh`, after the `app_update` call;
image change, so at the next update window):

1. Run `app_update` with its output captured (still printed) and detect
   `Error! App '<id>' state is 0x`.
2. On that error: rename `${SERVER_DIR}/steamapps` to
   `steamapps.bad-<date>` (delete an older `steamapps.bad-*` first, so at
   most one is kept), log it, and run `app_update` **once** more.
3. If the retry fails too: don't start ARK on old files. Log a clear message
   and go to the script's existing "sleep mode" (`sleep infinity`), not
   `exit`, because `--restart=unless-stopped` would otherwise restart the
   container and run SteamCMD again in a loop.
4. Take a lock (`flock` on `${SERVER_DIR}/.steamcmd.lock`, with a timeout)
   around the whole update, so two containers starting together never run
   SteamCMD on the shared install at once.
5. Simulate with a stub `steamcmd.sh` (error once, then success; error
   twice), then test on one server.

Earlier implementation notes:

- Capture SteamCMD's output; on the error, apply the smallest fix found
  above and retry `app_update` **once**.
- If the retry fails too, do **not** start ARK on old files: log a clear
  message and stop the container.
- Shared install: this only runs when a container is starting and already
  running SteamCMD, so it adds nothing a manual fix doesn't; item 18's
  update script must check the same result on its primary server before
  starting the others.
- Document the manual fix in the ASA README / `docs/operations.md`
  (agent-agnostic steps), and update `audit.md`.

### 24. ASA: GameAnalytics debug lines flood the container log (and send telemetry)
**Status: 🔭 TO DO (added 2026-11-28).** No image change for now
(maintainer: no container updates at the moment). **2026-12-01
(maintainer): no blocking of GameAnalytics**, so step 1 is dropped; only the
log filter (step 2) remains, at the next image change.
**Risk: 🟢 Low** for step 1 (template only, one server first); **🟡 Medium**
for step 2 (changes the launch line).

Item 15 (2026-11-18) moved ARK's GameAnalytics database to a tmpfs, but the
game still prints GameAnalytics debug output to stdout. On a live server
(2026-11-28) only 17 of the last 2000 container log lines were game lines;
the rest were `D Debug/GameAnalytics : Sending 'events' URL: https://api...`
and gzip/body lines. So the container log (Unraid's log view, `docker logs`)
covers only ~10 h and hides useful lines. It also shows ARK sending usage
events to GameAnalytics, a third-party analytics service.

Plan:

1. ~~**Block the endpoint (template only)**~~ (dropped 2026-12-01,
   maintainer decision): add
   `--add-host=api.gameanalytics.com:127.0.0.1` (check the exact host in a
   log line first) to Extra Parameters on **one** server. Check whether the
   lines stop or turn into retry/error lines, and that the server still
   starts, joins and saves. If it works, roll it out to the others and the
   bare template. Side benefit: no usage data leaves the server.
2. **If the lines remain, filter them at launch (image change):** in
   `start-server.sh`, pass the server's output through
   `grep --line-buffered -v 'Debug/GameAnalytics'` so only game lines reach
   the container log. Make sure the server PID lookup (`pgrep -f`) and the
   stop handler are unaffected; simulate, then test on one container.
3. Update README (template notes), `audit.md`, and close item 15's note.

### 25. ASA: stop handler stalls after DoExit, container force-killed (exit 137)
**Status: 🔭 TO DO (added 2026-12-01).** Fix with the next image change (no
image changes for now, maintainer).
**Risk: 🟢 Low** for saves (the save completes first); **🟡 Medium** for the
fix (changes the stop path; simulate, then test on one server).

Seen twice on the live cluster (2026-11-24 and 2026-12-01, two different
maps): `---SaveWorld: World Saved---`, `---Sending DoExit---`, ARK logs
`Closing by request`, and then **nothing more** from the stop handler (no
`Server still running, sending SIGTERM`, no `Server stopped`); Docker kills
the container at the stop timeout (exit 137). The handler should finish
within ~20 s after DoExit (exit wait <= 15 s + SIGTERM wait <= 5 s), so it
seems to hang, not to run out of time. Raising `--stop-timeout` to 120 s
(templates, 2026-11-28) only moves the kill later.

Suspect: `rcon_cmd 5 DoExit` in `start.sh`. `timeout 5` only sends SIGTERM
and waits forever if `rcon` ignores it (e.g. stuck on a connection the
closing server never answers). Investigate and fix:

1. Use `timeout -k 2 "$1" rcon ...` (force-kill after 2 more seconds), or
   send DoExit in the background and don't wait for its reply.
2. Log each step after DoExit (e.g. `---Waiting for the server to exit---`
   and the elapsed time) so a future hang shows where it is.
3. Simulate with a stub `rcon` that ignores SIGTERM; then test on one
   server: the stop must end with `---Server stopped---` and exit 143, not
   137.
4. Update the stop-timeout comment in `start.sh` (item noted in `audit.md`)
   in the same change.

## Future / research

### 14. Chore: Wine vs Proton / Proton-GE for the ASA server
**Status: ⏸️ PARKED (research done 2026-11-21, maintainer decision).**
Findings: [`docs/asa-proton-research.md`](docs/asa-proton-research.md).
No migration and no Proton image for now: no evidence Proton runs ASA better
or uses less RAM than Wine 11 + NTSYNC. **Trigger to restart:** a
Wine-specific problem Wine can't fix (e.g. Astraeos keeps crashing at idle,
or a game update breaks under WineHQ stable). Then follow steps 2-4 below
with the additions in the research doc (no middle image, pinned GE-Proton,
per-container prefix).
**Risk: 🟢 Low** for the research; **🔴 High** for any later migration
(new runtime under all 13 servers and the shared install).

Today the server runs under plain WineHQ stable (Wine 11) with NTSYNC. Proton
was tried before the monorepo and dropped because it needed Steam logins and
was painful in Docker (see `HISTORY.md`, 2026-11-07). Proton-GE (GE-Proton)
can run without the Steam client, so it may be worth another look.

1. **Research:** look for benchmarks and stability reports for ASA dedicated
   servers on Wine vs Proton vs Proton-GE: CPU and RAM use at idle and under
   load, tick/FPS, crash reports (especially idle crashes on newer maps like
   Astraeos and Lost Colony), mod compatibility, NTSYNC support, and how each
   is run headless in Docker without Steam (e.g. `umu-launcher` or
   `proton run`). Write the findings down (`docs/`) before deciding.
2. **Only if Proton looks better:** experiment in a **new, separate image
   folder**, for example `images/games/asa-proton-docker` with its own tag
   (e.g. `caaarrrlll/asa-proton`). Never change the working Wine image in
   place. At that point consider renaming `images/games/asa-docker` to
   `images/games/asa-wine-docker` so the two sit side by side. The rename
   touches the CI path filter, the build scripts, the workspace file,
   AGENTS.md, the README and the audit; do it as its own change.
3. **Test** on a single, non-cluster container (its own server files copy,
   not the shared install) before any cluster server uses it.
4. **Migration** (if ever): its own planned change, with the rollback tags in
   place, like ROADMAP item 1.

### 19. fluxer-aio: decentralised (federated) servers
**Status: ⏳ PENDING upstream (added 2026-11-22).** Nothing to do until
Fluxer itself supports decentralised servers. Once it does, investigate and
implement it in fluxer-aio.
**Risk: 🟡 Medium** (expected: new settings and probably new ports or proxy
routes; the existing data and backups must keep working).

When upstream ships it, check:

1. What it needs: new services or components, env vars, keys or secrets,
   ports, DNS records, reverse-proxy routes (e.g. `.well-known` paths).
2. Whether it fits the all-in-one image or needs something outside it.
3. Security: what becomes reachable from the internet, and what other
   servers can see or store.
4. Then implement: Dockerfile / `upstream/gen-env.py` inputs, README
   ("Settings", "Ports", "Requirements"), `templates/fluxer-aio.xml`,
   `audit.md`, and the operator steps in `docs/operations.md`.

The weekly release watch (`.github/workflows/fluxer-release-watch.yml`)
opens a PR for every new Fluxer release; check its release notes there.

### 20. fluxer-aio: resource investigation (RAM per server)
**Status: 🔭 TO DO (added 2026-11-22).** Blocks item 21 (softly).
**First data point (2026-12-01, verified on Unraid via read-only `stats`):**
the official Fluxer image (ROADMAP 26), idle a few minutes after setup with
an external PostgreSQL: **~494 MiB RAM**, ~2 % CPU. Re-measure with the group
using it (voice call included) before deciding item 21.
**Risk: 🟢 Low** (measuring only).

We don't know how much RAM fluxer-aio needs, or what running **several
Fluxer servers** (instances) would cost. Measure before planning a move:

1. Current use: `docker stats --no-stream` for fluxer-aio, plus the share of
   the shared Postgres and Redis it uses, at idle and during a voice call.
2. Per component inside the image (api, gateway, media proxy, LiveKit,
   NATS, Meilisearch, SeaweedFS, router Caddy): which ones dominate.
3. What a second (third, …) instance would add: which parts are per
   instance and which could be shared.
4. Write the numbers down (`docs/`), as the input for item 21.

### 21. fluxer-aio: move to a small host such as a Raspberry Pi (investigate)
**Status: 🔭 INVESTIGATE (added 2026-11-22). Soft-blocked by item 20**: the
RAM needs (especially for several servers) decide whether a Pi is big enough.
**Risk: 🟢 Low** for the investigation; **🔴 High** for the migration itself
(moves the live chat database).

1. **Can it run there:** a Pi is ARM (`arm64`). The image is built for
   `amd64` only today; check whether every upstream Fluxer component (copied
   from their images by digest), s6-overlay and the other parts exist for
   `arm64`, and what a multi-arch CI build would need.
2. **Integrations:** today fluxer-aio relies on an external Postgres, Redis
   and Caddy on the Unraid host. On another host, either keep using them over
   the LAN, or (optional, decide after the investigation) **expand the AIO
   with its own isolated Postgres, Redis and Caddy** for a fully standalone
   box. Compare RAM, backups, TLS/DNS, router port forwards (voice 7881/tcp,
   7882/udp) and what stays on Unraid.
3. **Migration steps** (only if the investigation says go; written for
   anyone in `docs/operations.md` or the README):
   1. Take and verify a backup of the current database (`fluxer-aio-backup`,
      plus a `pg_dump -Fc` checked with `pg_restore --list`), and copy
      `/data` (secrets, uploads).
   2. Set up the new host and restore the database into its Postgres.
   3. Point DNS / the reverse proxy and the port forwards at the new host.
   4. Check login, messages, uploads and voice; keep the old install stopped
      but intact as the rollback until the new one has run for a while.

### 23. Privacy comparison: Discord vs hosted Fluxer and hosted Stoat (investigate)
**Status: 🔭 INVESTIGATE (added 2026-11-26, maintainer).** Research only;
the outcome may lead to a planned migration of the maintainer's friend group
from Discord to Fluxer.
**Risk: 🟢 Low** (research and docs).
**Part 1 done 2026-11-27:** Discord vs hosted Fluxer in
[`docs/privacy-comparison.md`](docs/privacy-comparison.md). Fluxer is
clearly better on ads, tracking, AI use and age checks; weaker on
encryption (nothing end-to-end encrypted yet; Discord's calls are) and its
hosted data is in the US. **Part 2 done 2026-11-27:** hosted Stoat stores
data in the EU/UK (its one advantage) but makes no E2EE claim and its
documents say nothing on AI use, retention, telemetry or funding. **Part 3
done 2026-11-27:** self-hosting removes both concerns as far as Fluxer the
company goes; remaining outside contacts are small and mostly our choice
(Google STUN for the server's IP, Klipy/YouTube keys, link-preview fetches,
push relay only if enabled). E2EE only via Fluxer's roadmap (calls in 2026,
DMs stable H1 2027). Next: step 5 below (plan the migration) if wanted.

Trigger: Discord's privacy policy update (published 2026-11-23, effective
2026-12-15). Compared with the 2025-09-29 version, it adds: age assurance
(region from IP/device, third-party ID/selfie checks, an age-estimation
model, age-signal logs); sponsored content personalized **by default**
outside consent regions, plus advertising IDs and ad interaction data; more
explicit machine-learning use ("features or machine learning models");
voice/video wording "generally does not access or store", with Clips as the
exception; wider disclosure (server content in search results, Family Center
parent access, gaming platforms, child-safety task forces).
Sources: https://discord.com/privacy and
https://discord.com/terms/privacy-policy-september-2025.

1. **Compare the hosted (not self-hosted) services** of Fluxer and Stoat
   with Discord, point by point from their own privacy policies and terms:
   data collected; age verification; ads, tracking, analytics and
   advertising IDs; AI/ML use of content; voice/video handling and
   encryption (E2EE for DMs or calls?); sharing with third parties and
   authorities; retention and deletion; data export; where data is hosted
   and which law applies; who runs the service and how it is funded (what
   keeps it from adding ads later); open source and self-host option.
2. **Self-hosted fluxer-aio as the baseline:** what changes when the data is
   on our own server (we control retention and access, but also carry the
   backup, security and uptime duty; push notifications or other parts may
   still go through upstream services; check which).
3. **Features the group needs** (on hosted and self-hosted): text, voice,
   video and screen share, mobile apps, bots (botsu already connects to
   fluxer-aio), notifications, moderation, and importing or bridging
   Discord history if that matters.
4. **Write it up** (`docs/`) as a comparison table plus a recommendation.
5. **If the recommendation is a move to Fluxer:** plan the migration as its
   own item (which instance, hosted or our fluxer-aio; invites and accounts;
   bots; a period running both; what happens to the Discord server). Ties
   in with items 20/21 (resources, possible move to its own host) and 19
   (federation).

## Suggested order

0. **Test first:** done 2026-11-18 (housekeeping items 5 + 7 closed). Item 15
   (GameAnalytics log flood) done 2026-11-18, see `ROADMAP_HISTORY.md`.
1. ⏸️ Item 14 (Wine vs Proton) parked 2026-11-21 until its trigger; research
   in `docs/asa-proton-research.md`.
2. ⏸️ Item 1 stays parked until a dedicated planning session; plan item 18
   (coordinated game update) in the same session.

Rollback for any of these: ASA README → "Rolling back to an earlier image".
