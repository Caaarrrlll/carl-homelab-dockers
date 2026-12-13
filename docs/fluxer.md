# Fluxer (official image) on Unraid

How to run Fluxer's own container image, `ghcr.io/fluxerapp/fluxer`, behind
your own reverse proxy and with your own PostgreSQL, using the bare template
[`templates/fluxer.xml`](../templates/fluxer.xml). Fluxer's documentation:
<https://docs.fluxer.com/operator/docker/>.

This replaced `caaarrrlll/fluxer-aio` (retired 2026-12-13): Fluxer stopped
publishing the Compose bundle that image was built from and now ships one
official container that does the same (ROADMAP item 26, migration record in
[`history/2026-12-13-fluxer-official-migration.md`](history/2026-12-13-fluxer-official-migration.md)).

Placeholders: `<domain>` (your Fluxer domain), `<unraid-ip>`, `<host-port>`
(the host port for Fluxer's HTTP), `<pg-container>` (your PostgreSQL
container), `<data path>` (the template's Data folder), `<version>` (a
Fluxer release such as `2026.1201.31153`).

## What runs where

| Part | Where |
|---|---|
| API, gateway, media proxy, Rust services, voice server (LiveKit), search (Meilisearch), NATS, internal web server | Inside the container, run by Fluxer's `fluxerd` |
| Database | Your PostgreSQL server (`FLUXER_POSTGRES_URL`); the bundled one is not used |
| HTTPS | Your reverse proxy; Fluxer serves plain HTTP on 8080 (`FLUXER_EDGE_MODE=proxy`) |
| Redis | Not needed (Fluxer keeps its cache in PostgreSQL) |
| Uploads, search index, generated passwords and keys, Fluxer's own backups | The Data folder (`/var/lib/fluxer`) |

## Setup

1. **Database.** On your PostgreSQL server (as an admin user):

   ```sql
   CREATE ROLE fluxer LOGIN PASSWORD '<strong password>';
   CREATE DATABASE fluxer OWNER fluxer;
   REVOKE ALL ON DATABASE fluxer FROM PUBLIC;
   ```

   On a server shared with other apps, see
   [`shared-postgres.md`](shared-postgres.md) (one role per app, host
   networking, `max_connections`).
2. **Data folder.** Fluxer runs as user 65532 inside the container, so the
   folder must belong to it. In the Unraid terminal:

   ```bash
   mkdir -p <data path>
   chown 65532:65532 <data path>
   ```

3. **Template.** Copy `templates/fluxer.xml` to
   `/boot/config/plugins/dockerMan/templates-user/my-fluxer.xml`, then
   **Docker → Add Container → my-fluxer**. Fill in:
   - **Domain:** `<domain>`.
   - **PostgreSQL URL:**
     `postgres://fluxer:<password>@<unraid-ip>:5432/fluxer`.
   - **HTTP Port:** `<host-port>`.
   - **Data:** `<data path>`.
   - Leave **Edge Mode** on `proxy`. The Repository field names an exact
     version on purpose (see "Updating").
4. **Reverse proxy.** Forward everything for `<domain>` (all paths,
   websockets) to `<unraid-ip>:<host-port>`. For Caddy:

   ```
   <domain> {
       reverse_proxy <unraid-ip>:<host-port>
   }
   ```

   Keep `<host-port>` reachable only from your LAN: Fluxer trusts
   client-address headers from private networks.
5. **Router.** Forward **TCP 7881** and **UDP 7882** to the Unraid server for
   voice and video. Calls go there directly, not through the reverse proxy.
6. **First start.** Start the container and wait until Unraid shows it as
   `healthy` (a minute or two: Fluxer creates its tables, passwords and
   keys). Then:

   ```bash
   docker exec fluxer fluxerd setup-token
   ```

   Open `https://<domain>`, enter the token and create the admin account.
7. **Optional:** GIF search (Klipy key) and YouTube link previews (YouTube
   API key) in the template or in the admin panel; email (SMTP) settings are
   in Fluxer's environment reference.

## Backups

Two parts, taken at about the same time:

1. **Fluxer's own backups** (template default: daily at 03:00, 7 kept) go to
   `<data path>/backups`. They hold uploads, the search index, generated
   passwords and keys, but **not** the database, because it is external.
   A backup on demand:

   ```bash
   docker exec fluxer fluxerd backup --out - > fluxer-$(date +%F).tar.zst
   ```

2. **The database**, with PostgreSQL's own tools, e.g. nightly:

   ```bash
   docker exec <pg-container> pg_dump -U postgres -Fc fluxer > fluxer-db-$(date +%F).dump
   ```

Copy both off the server with your normal backup job. Check a Fluxer backup
without changing anything:

```bash
docker exec -i fluxer fluxerd restore --check - < fluxer-<date>.tar.zst
```

## Updating

Fluxer publishes releases often; nothing updates until you change the tag.
An **older version can't run on data a newer one has upgraded**, so every
update starts with a backup:

1. Take both backups above (Fluxer's and the database dump).
2. Unraid → Docker → edit **fluxer** → change the tag in **Repository** to
   the new `<version>` (list: <https://github.com/fluxerapp/fluxer/releases>,
   the `fluxer-release@<version>` entries) → **Apply**.
3. Wait for `healthy`, then sign in and check a channel and a call.

## Rollback

1. Stop the container.
2. Restore the database dump from before the update (as the PostgreSQL
   admin user):

   ```bash
   docker exec <pg-container> dropdb -U postgres fluxer
   docker exec <pg-container> createdb -U postgres -O fluxer fluxer
   docker exec -i <pg-container> pg_restore -U postgres -d fluxer --no-owner --role=fluxer < fluxer-db-<date>.dump
   ```

3. Put the old `<version>` back in **Repository** → **Apply**.
4. Restore Fluxer's own backup from the same time:

   ```bash
   docker exec -i fluxer fluxerd restore - < fluxer-<date>.tar.zst
   ```

Anything posted after the backups is gone.

## Outside contacts

What this setup still sends off the server (details in
[`privacy-comparison.md`](privacy-comparison.md), part 3):

- **STUN** (finding the public IP for voice): Google's servers by default;
  set **Voice Public IP** and **Voice Detect IP** = `false` to avoid it.
- **Klipy / YouTube:** only if a key is set; requests come from the server.
- **Link previews:** the server fetches linked pages itself.
- **Update check:** off (`FLUXER_UPDATE_CHECK=false`).
- **Mobile push relay:** only if enabled in the admin panel and by the user.
