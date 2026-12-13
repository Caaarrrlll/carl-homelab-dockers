# Roadmap History

Historical record of completed roadmap items. The live roadmap is
`ROADMAP.md`. Archive only: read it when a task needs past context, not as
instructions.

Maintenance rule (see `ROADMAP.md`): when an item is confirmed complete, move
it here as one short entry (newest first) and delete it from the live
roadmap. Item numbers are never reused.

---

## 26. Fluxer: fluxer-aio replaced by the official image (done 2026-12-13)

Fluxer stopped publishing the Compose bundle fluxer-aio was built from
(2026-11-30) and started shipping its own single-container image
`ghcr.io/fluxerapp/fluxer`, which does the same and needs no Redis. Done:
`templates/fluxer.xml` and `docs/fluxer.md`; fresh start on a new database
on the shared PostgreSQL 18 (confirmed: bundled PostgreSQL stays off); keys
set; push relay accepted; fluxer-aio retired on Unraid and in the repo
(image folder, template, CI entry and the release watch workflow removed;
docs archived in `docs/history/2026-12-13-fluxer-*`). Nightly database dump
skipped for now (not in use yet). Optional on Unraid: drop the old `fluxer`
database and rename `fluxer2` to `fluxer`. Record:
`docs/history/2026-12-13-fluxer-official-migration.md`.

## 22. ASA: SteamCMD "state is 0x6" update failures (closed 2026-12-13)

On the first game update after every fresh install, SteamCMD ended with
`Error! App '2430930' state is 0x6 after update job.` without downloading
anything (manifest: `StateFlags 6`, `UpdateResult 6`, `BytesToDownload 0`,
target build newer), and the server started on the old game version. Seen
2026-11-26, 12-05, 12-11, 12-12 and 12-13. Fix (`a37de8f`): `start-server.sh`
holds an `flock` around SteamCMD (cluster servers update one at a time); on
`0x6` it renames `steamapps` to `steamapps.bad-<date-time>` and retries
once, else sleep mode instead of starting on old files. Recovered by itself
on Unraid 2026-12-12 (ARK 101.9 -> 101.22) and 2026-12-13 (101.22 ->
101.26). Clearing SteamCMD's `appcache` first was tried (`430400e`) and did
not help, so it was removed again. Cost per game update: a full verify and
a ~15 GB download.

## 25. ASA: stop ends in exit 137 (closed 2026-12-09, accepted)

Every stop saved the world, then Docker hard-killed the container at the
stop timeout (exit 137). Four image changes (`988fc69`, `6a77bfc`,
`4bdfd2d`, `e252e5a`) narrowed it down with log lines: about 5 s after
ARK's `Closing by request`, while it frees ~15 GB of memory, the container
stalls completely: process scans, new processes and finally even shell
built-ins stop running. That is outside the script, and harmless: the world
is saved and the cluster lock released before it. Accepted by the
maintainer; the template keeps `--stop-timeout=60` (raising it only made
stops wait longer). The stop handler keeps the improvements (PIDs noted once,
`kill -0`, progress lines, no processes started after DoExit). Explained in
the ASA README ("Stopping and saving").

## 24. ASA: GameAnalytics debug lines in the container log (done 2026-12-09)

New `GA_LOG_FILTER` (default `1`, template toggle "Hide GameAnalytics Log
Lines") filters `D Debug/GameAnalytics` lines from the server output and
the followed log (`988fc69`). Confirmed on Unraid: 0 such lines after the
start. Blocking the GameAnalytics endpoint was dropped (maintainer).

## 23. Privacy comparison: Discord vs Fluxer vs Stoat (closed 2026-12-09)

Three parts, all 2026-11-27, in `docs/privacy-comparison.md`: Discord's new
policy vs hosted Fluxer (Fluxer better on ads, tracking, AI use, age
checks; weaker on encryption and US hosting), hosted Stoat (EU/UK data, but
thin documents), and self-hosted Fluxer (removes both hosted concerns; small
outside contacts remain). Its follow-up, moving to self-hosted Fluxer, became
ROADMAP 26. The two open points (iOS push behaviour; the outside contacts
on the official image) moved into 26's test list.

## 14. Wine vs Proton / GE-Proton for the ASA server (closed 2026-12-09)

Researched 2026-11-21 (`docs/history/2026-11-21-asa-proton-research.md`):
GE-Proton now runs without Steam, but nothing showed it runs the ASA server
better or with less RAM than Wine 11 + NTSYNC, the idle crashes that
prompted the item were fixed under Wine (Lost Colony and Astraeos confirmed
stable), and Proton's self-upgrading prefix conflicts with the shared
install. Closed by the maintainer: no benefit in moving to Proton.

## 9. Unused packages removed from the ASA image (done 2026-11-21)

`screen` (`7ce1b33`) and `xvfb` (`ae4af3c`) removed from `asa-wine`: no
script used them. Each was tested on Unraid by the maintainer (no new
warnings, server joinable, save on stop works). Gain is image size and build
time only, no RAM. They were thought to silence log warnings; they didn't.
`winbind` stays (Wine uses `ntlm_auth`).

## 16. CI driven by one list of images (done 2026-11-21)

`.github/images.json` lists every image and its parent;
`.github/scripts/plan-builds.py` decides what to build (push: changed images
plus everything built on them; CI-file changes, tags and the monthly schedule:
all non-opt-in; manual: named images or all; Fedora opt-in) and prints the
plan in the run summary; `.github/actions/build-image` builds and tags every
image; build jobs run per dependency level (Wine and fluxer-aio in parallel).
Local build scripts removed and the monthly schedule added the same day.
Commits 0db7510, db5aadf, 3596ce6; dry run 44900714021 and fluxer-aio build
44900748621 green.

## 17. fluxer-aio: back up, upgrade, verify, then clean up (done 2026-11-21)

Before a new Fluxer release first starts, fluxer-aio backs up the Fluxer
database (pg_dump 18 + secrets.env into `/data/backups`), validates it
(archive list + full read + SHA-256), and does not start Fluxer if that
fails. The release is recorded as good only after the health check passes
(10 min), then the newest 3 verified backups are kept; corrupt or failed
backups are never deleted and never push a good one out. Commits 5b7582a,
d1d3076; live-tested on Unraid with the 2026.1118.90548 -> 2026.1120.164141
update. Details: fluxer-aio README "Backups", audit.md, HISTORY 2026-11-21.

## Completed 2026-11-18: 15. GameAnalytics log flood

- **Problem:** every server logged `database disk image is malformed` and
  `Database too large. Event has been blocked.` every ~8 s.
- **Cause:** ARK's GameAnalytics database
  (`WINE64/drive_c/users/steam/AppData/Local/GameAnalytics/<key>/ga.sqlite3`)
  sat in the shared Wine prefix, so all 13 servers wrote to one file (6.7 MB
  on 2026-11-18 00:10, 12 MB by 07:26).
- **Fix:** template Extra Parameters `--tmpfs
  /serverdata/serverfiles/WINE64/drive_c/users/steam/AppData/Local/GameAnalytics:rw,size=64m,mode=1777`:
  a private in-memory folder per container, empty on every start; no image
  change. Rolled out with `asa-rollout.sh` + `align-asa-templates.sh` (network
  share); the script only restarts the servers that were running.
- **Rejected:** an image-made symlink to `/tmp` (needs a rebuild; dangling
  link on rollback).
- **Verified live 2026-11-18:** Lost Colony + Ragnarok each show their own
  `tmpfs` with a fresh `ga.sqlite3` (07:34 / 07:35); the host folder is
  empty; no malformed / `db_too_large` lines; normal GA chatter remains, plus
  one harmless `Validation fail … Device:Manufacturer:` warning per start
  (ARK's own bad event, not the database).

## Completed 2026-11-17 (ASA cleanup, commits `6b930a6`, `beb0b6b`)

Found in the 2026-11-17 full-repo review. Full detail: `HISTORY.md`
(2026-11-17) and the ASA `audit.md` change log.

- **2. Per-server logs**: shared `ShooterGame.log` replaced by
  `<LOG_PREFIX or MAP>-ShooterGame.log` via `-LOG=` (verified on ASA first);
  `tail -F` survives rotation; falls back to `ShooterGame.log`. Confirmed live
  2026-11-18: no more overlap in the Unraid log viewer.
- **3. Save on stop**: RCON `SaveWorld` → `DoExit` → `SIGTERM` fallback
  (`gorcon/rcon-cli` 0.10.3, SHA-256 pinned), RCON + autosave on the launch
  URL, template `--stop-timeout=60`. First live test made no save (trap order
  + `pidof`); fixed in `beb0b6b`, re-test passed.
- **4. Argument quoting**: launch arguments built as a bash array; the URL
  stays one argument, so names/passwords with spaces work (`?` still can't be
  used).
- **5. Permissions**: dropped the recursive `chmod 770` and `DATA_PERM`;
  `chown` only for mismatched files; Unraid convention (folders 777, files
  666, `UMASK=000`).
- **6. Image labels**: `source` → this monorepo; ASA got `licenses=MIT` +
  `LICENSE`.
- **7. Rollback tags**: CI pushes `YYYY-MM-DD` / `sha-<commit>`, keeps
  `previous`; manual **Retag image** workflow.
- **8. Fedora opt-in locally**: `BUILD_FEDORA=1` in the build scripts,
  matching CI.
- **10. Small script fixes**: `DEBUG` string compare, SteamCMD over HTTPS,
  `COPY` instead of `ADD` (Steam-credentials-in-`ps` accepted in the audit).
- **11. Base image READMEs**: Debian and Wine READMEs rewritten.
- **12. Unraid template**: `templates/asa-wine.xml` aligned with and verified
  against the 13 live templates; the live ones aligned via
  `align-asa-templates.sh`.
- **13. Workspace file**: `templates/`, `docs/`, `scripts/` added.
