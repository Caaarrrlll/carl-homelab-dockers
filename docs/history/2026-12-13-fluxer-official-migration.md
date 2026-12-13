# Plan: fluxer-aio → official Fluxer image

ROADMAP item 26. Started 2026-12-01, **done 2026-12-13** (archived; summary
in `HISTORY.md`). Outcome: the official image runs on Unraid with a fresh
start on a new database (`fluxer2`) on the shared PostgreSQL 18; Klipy and
YouTube keys set; push relay accepted; fluxer-aio retired on Unraid and in
the repo (image folder, template, CI entry and release watch removed; its
README and audit archived next to this file). Not done, by decision: the
nightly database dump (self-hosted Fluxer not in use yet). Step 7 done
2026-12-13: old `fluxer` database dropped, `fluxer2` renamed to `fluxer`,
template URL updated; Fluxer healthy afterwards (verified via read-only
access).

## Why

Fluxer stopped publishing the Docker Compose bundle that `fluxer-aio` is
built from (`https://docs.fluxer.com/compose/latest` → HTTP 410, release
watch failed 2026-11-30). The last bundle release is 2026.1124.80040, and
the old layout "gets no more releases, and that includes security fixes".
Fluxer now ships one official container, `ghcr.io/fluxerapp/fluxer`, that
does what fluxer-aio does:

| Part | fluxer-aio (ours) | Official image |
|---|---|---|
| API, gateway, media proxy, Rust services, LiveKit, NATS, Meilisearch | Inside, under s6 | Inside, under `fluxerd` |
| PostgreSQL | External (shared server) | Bundled, or external via `FLUXER_POSTGRES_URL` (14+) |
| Redis | External | Not needed (cache in PostgreSQL) |
| TLS / reverse proxy | External (Caddy) | Bundled, or `FLUXER_EDGE_MODE=proxy`: plain HTTP on 8080 behind our proxy |
| Backups | `fluxer-aio-backup` | Built in (`FLUXER_BACKUP_*`) |
| Updates | Our release watch + CI rebuild | New image tag from Fluxer |
| Architectures | amd64 | amd64 and arm64 |

So the image we maintain is no longer needed. Following this repo's rule
("a service that only needs an Unraid wrapper gets a template"), fluxer-aio
is replaced by `templates/fluxer.xml` for the official image.

## Starting point

- fluxer-aio is **switched off and not in use yet** (maintainer,
  2026-11-28). Its data: the `fluxer` database on the shared PostgreSQL
  server, plus `/data` (`secrets.env`, uploads in `objects/`, search index,
  backups on the backup share).
- The bot (botsu) connects to it; it has to be pointed at the new instance
  (new token if we start fresh).
- The reverse proxy forwards the Fluxer domain to fluxer-aio's host HTTP
  port; voice uses 7881/tcp and 7882/udp, forwarded on the router.

## Decisions (maintainer)

1. **Fresh start or import?** Recommended: **fresh start**. Nobody uses the
   instance yet, so there is nothing worth carrying over, and Fluxer's import
   path is written for its own old Compose layout, not for fluxer-aio's
   (external Postgres, files under `/data`). Import only if test
   communities, the bot setup or accounts must survive; then step 1 checks
   whether it works.
2. **Database:** recommended: keep using the shared PostgreSQL server
   (`FLUXER_POSTGRES_URL`), in a **new** database (e.g. `fluxer2`, owned by
   the existing `fluxer` role). The old `fluxer` database stays untouched as
   the rollback point. Alternative: the bundled PostgreSQL inside the
   container (simpler, but a second database server and its own backups).
3. **Release watch:** switch its schedule off now, so it stops failing every
   Monday (step 0).

## Steps

Each step lists who does it. Nothing on the server changes before step 3.

0. **Stop the failing release watch** (repo, now): disable the
   `Fluxer release watch` workflow's schedule. It is deleted in step 6.
1. **Read the release files in full** (repo): `compose.yaml` and
   `fluxer.env` of the newest `fluxer-release@<version>`. Write down every
   setting we need and map fluxer-aio's template settings to the new names:
   domain, proxy mode and trusted proxies, external PostgreSQL URL, voice
   (public IP / STUN, ports 7881/7882), Klipy and YouTube keys, email,
   backups (`FLUXER_BACKUP_*`), the update check (`FLUXER_UPDATE_CHECK`,
   keep off), data path and owner (UID 65532), health check, stop grace
   period (Fluxer's own compose uses 130 s). If importing: confirm whether
   the manual import accepts fluxer-aio's data.
2. **Write the template and docs** (repo): `templates/fluxer.xml` (bare,
   generic defaults only), and a setup / update / backup / rollback section
   in plain steps (new `docs/fluxer.md`, linked from `docs/operations.md`).
   Checks: XML parses, redaction grep.
3. **Prepare on Unraid** (maintainer, exact commands in the tracker):
   1. Keep fluxer-aio stopped (it would clash on the host and voice ports).
   2. Take a final `pg_dump -Fc` of the old `fluxer` database and copy
      fluxer-aio's `/data` folder aside (rollback point).
   3. Create the new database (fresh start) on the shared PostgreSQL server,
      named `fluxer2` for now (owned by the existing `fluxer` role); it is
      renamed to `fluxer` in step 7.
   4. Create the new data folder, owned by `65532:65532`.
   5. Add the container from `templates/fluxer.xml`, using the **same host
      HTTP port** fluxer-aio used, so the reverse proxy needs no change.
4. **First start and setup** (maintainer, then read-only checks): container
   `healthy`, `GET /_health` returns `OK`, setup token from
   `fluxerd setup-token`, admin account created, Klipy/YouTube keys set.
5. **Test** (maintainer + read-only logs): sign-in through the domain, text,
   uploads, GIF search and link previews, voice and video (from outside the
   LAN), the bot connects (new token if fresh), a built-in backup runs and
   is readable. Check the outside contacts again for ROADMAP 23 part 3
   (STUN, update check, push relay off).
6. **Retire fluxer-aio** (repo, after a week of the new instance running):
   remove it from `.github/images.json` and the Retag workflow list (commit
   with `[skip ci]`), delete the release watch workflow and the
   `fluxer-backup` User Script note, move `images/apps/fluxer-aio`'s README
   and `audit.md` content to `docs/history/`, delete the image folder and
   `templates/fluxer-aio.xml`, update `AGENTS.md`, `README.md`,
   `docs/shared-postgres.md` and `HISTORY.md`. The Docker Hub tags stay for
   rollback.
7. **Clean up on Unraid** (maintainer, after step 6, separately confirmed):
   remove the old container and template, the old `fluxer` database and
   fluxer-aio's data folder, and the old nightly `fluxer-backup` User Script.
   Then rename the new database to the final name (maintainer, 2026-12-01),
   with the new container stopped: `DROP DATABASE fluxer;` then
   `ALTER DATABASE fluxer2 RENAME TO fluxer;`, change the end of the
   template's PostgreSQL URL from `/fluxer2` to `/fluxer`, start it again.

## Step 1 findings (2026-12-01)

Read: release `fluxer-release@2026.1201.31153` (`compose.yaml`,
`fluxer.env`) and the operator docs (docker, environment, backups,
upgrades, how-it-works, requirements). Image tags on ghcr.io: dated
versions (several per day around 2026-11-29 to 2026-12-01) plus `latest`.

| fluxer-aio template | Official image (`templates/fluxer.xml`) |
|---|---|
| HTTP port 8080 (internal router) | 8080 with `FLUXER_EDGE_MODE=proxy` (same; same host port, so the reverse proxy is unchanged) |
| Voice 7881/tcp, 7882/udp | Same (`FLUXER_LIVEKIT_TCP_PORT` / `_UDP_PORT`) |
| Data `/data` | `/var/lib/fluxer`, owned by **65532:65532** (chown before first start) |
| Backups `/data/backups` (our script, DB only) | `/var/lib/fluxer/backups` (`FLUXER_BACKUP_SCHEDULE/HOUR/KEEP`); **without the external DB**, so the DB needs its own dump |
| `FLUXER_DOMAIN` | Same |
| Postgres host/port/db/user/password | One masked `FLUXER_POSTGRES_URL` (the separate host/port fields only apply to the bundled database) |
| `FLUXER_KV_URL` (Redis) | Dropped (cache in PostgreSQL) |
| DB pool sizes | Dropped (Fluxer's defaults; watch `max_connections` on the shared server) |
| Voice public IP / detect IP / TURN | `FLUXER_LIVEKIT_NODE_IP`, `FLUXER_LIVEKIT_USE_EXTERNAL_IP` (STUN default: Google) |
| UID / GID 99/100 | Fixed UID 65532 |
| Klipy / YouTube keys (set later) | `FLUXER_KLIPY_API_KEY`, `FLUXER_YOUTUBE_API_KEY` (or admin panel) |
| — | `FLUXER_UPDATE_CHECK=false` (default), `FLUXER_INSTALL_METHOD=docker`, `--stop-timeout=130` (Fluxer: Docker's 10 s default cuts PostgreSQL's shutdown) |

Other findings:

- Behind a proxy, Fluxer trusts client-address headers from **private
  networks** by default, so the HTTP host port must stay LAN-only.
- **Version pinning:** the template names an exact version. An older
  version can't run on data a newer one upgraded, and with an external
  database Fluxer's own backups don't cover the database, so each update
  needs a database dump first (written in `docs/fluxer.md`, "Updating").
- **Confirmed at the first start (2026-12-01):** with `FLUXER_POSTGRES_URL`
  set, `fluxerd ps` lists meilisearch, livekit, rust (unfurl, push,
  app-proxy, admin), api, gateway and media-proxy, and **no PostgreSQL**:
  the bundled database doesn't run. **PostgreSQL 18 works:** once the new
  database existed, every part (incl. rust and api) reported `healthy`.
- First start on Unraid: host port 8080 was taken by another container, so
  the HTTP port is mapped to another host port (the one fluxer-aio used).
- Import was not checked: the maintainer chose a fresh start.

## Rollback

Until step 7 everything old is kept: stop the new container, start
fluxer-aio again (its database and `/data` are untouched, its image is still
on Docker Hub). After step 7 there is no way back to fluxer-aio, which is why
step 7 waits for a week of normal use.

## Affected roadmap items

- 19 (federation): now follows the official image's releases.
- 20/21 (RAM, move to a small host): re-measure on the official image;
  arm64 is now native, which makes a Raspberry Pi possible.
- 23 part 3: re-check the outside contacts on the official image.
- Tracker step 12 (fluxer-aio backup retention): replaced by Fluxer's
  built-in backups; close it at step 6.
