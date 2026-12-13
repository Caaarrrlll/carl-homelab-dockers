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

**Managed shutdown (maintainer, 2026-12-09; planning only, do not
implement yet):** the same tool should also offer a plain **announced
shutdown** (not only for updates): when triggered, warn players on every
running server that the servers go down in **10 minutes**, so they can get
to base or a safe spot and log out; reminders during the countdown (e.g. at
10, 5 and 1 minute); then save and stop each server as today. Rules:

- A **normal stop** (Unraid Docker tab, `docker stop`, array stop, reboot)
  stays exactly as it is now: save, then stop at once, with no countdown.
  The maintainer stops servers manually and immediately when nobody is
  online, so a manual stop must never wait or "panic".
- The countdown is only for the explicit "managed shutdown/restart"
  trigger (host-side script or User Script), never built into the
  container's stop handler.
- Idea to decide in planning: skip the countdown automatically when RCON
  `ListPlayers` shows nobody online on any server.
- The coordinated update (above) reuses this as its warn-and-wait part.

Open questions: how to tell "server is up" reliably from the log; whether
non-primary containers should skip SteamCMD (item 1, point 5); schedule vs
manual trigger; the grace period and reminder times as settings.

### 19. fluxer-aio: decentralised (federated) servers
**Status: ⏸️ PARKED until further notice (maintainer, 2026-12-09).**
⏳ Pending upstream (added 2026-11-22). Nothing to do until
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
**Status: ⏸️ PARKED until further notice (maintainer, 2026-12-09).**
🔭 Investigate (added 2026-11-22). Soft-blocked by item 20: the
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

## Suggested order

0. **Test first:** done 2026-11-18 (housekeeping items 5 + 7 closed). Item 15
   (GameAnalytics log flood) done 2026-11-18, see `ROADMAP_HISTORY.md`.
2. ⏸️ Item 1 stays parked until a dedicated planning session; plan item 18
   (coordinated game update) in the same session.

Rollback for any of these: ASA README → "Rolling back to an earlier image".
