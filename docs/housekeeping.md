# Housekeeping

Open **verification work on the running system**. Items 1–4 come from the
NTSYNC / Wine 11 migration (`docs/history/2026-11-07-ntsync-wine11.md`,
closed 2026-11-07); items 5–6 from the 2026-11-17 ASA cleanup (see
`HISTORY.md`). Nothing here needs a code change until an item is confirmed or
discarded. Code/doc work to do later lives in `ROADMAP.md`.

| # | Item | Status | Notes |
|---|---|---|---|
| 2 | Re-check CPU at full player load | **optional** | Idle reference (2026-11-07): ~2.7–2.9% of one core vs ~high-3% pre-NTSYNC. Expect the gap to widen with concurrent player/entity load; compare `docker stats` CPU% and tick responsiveness under a full session. |
| 3 | Fedora base image re-activation | **parked** | `images/systems/fedora-base` is unused and opt-in in CI (`.github/images.json`: built only when named or its files change). Re-enable when a workload actually needs it (see AGENTS.md note). |
| 6 | Confirm the idle-crash fixes on newer maps | **Lost Colony confirmed 2026-11-21; Astraeos leaning solved (2026-11-24, not a full pass)** | Crashes seen on Astraeos / Lost Colony after a long idle period; Astraeos also used to break after a restart. **2026-11-24 (maintainer):** Astraeos has had several clean start-ups and shutdowns since the fixes, but no long running period yet; estimated ~65% that it is solved. Still to see: a long uptime (idle past the old crash window) followed by a clean restart. **2026-11-26 (maintainer):** more successful boots, but still no very long running session: a power outage and game updates have kept restarting it, so the long-run check hasn't been possible yet. **2026-11-28 (read-only check + maintainer):** up since 2026-11-27 15:13 UTC (~20 h), no restarts, no crash/error lines in the readable log, the automatic wild-dino wipe ran fine at 02:30 UTC, and the 2 h 15 min `.ark` snapshots are continuous since the start. Plan: let it reach ~48 h, then restart to confirm it boots. **2026-12-01 (verified on Unraid via read-only access):** still up since 2026-11-27 15:13 UTC, about 98 h, no restarts and no crash/error lines: **the long run passed.** Only the boot test is left; the maintainer's planned restart (a save revert for a player, client-side crash, unrelated to the server) counts as that test. Changes made 2026-11-17: `vm.max_map_count=1048576`, a swapfile on the cache drive, `--shm-size=4g`, `ulimit -s 8192`. Leave a server on one of these maps idle past the old crash window, then check uptime and the log. If it still crashes, note which change to revisit. |

## Record

When an item is confirmed, note the date and result below (and delete it from
the table):

- 2026-11-28 — Item 8, autosave every 15 min confirmed on Astraeos: the
  main save file (`SavedArks/<map>/<map>.ark`) moved from 13:30 to 13:45
  local between two checks, with nobody online, so ARK saves every 15 min
  even when empty. ARK doesn't log autosaves to `ShooterGame.log`; check the
  file time instead. The timestamped `<map>_<date>.ark` files are ARK's own
  snapshots of every 9th save (every 2 h 15 min).

- 2026-11-21 — Items 1 + 4, NTSYNC survives a reboot: after the maintainer's
  reboot, `lsmod` shows `ntsync` loaded and `/dev/ntsync` exists (created at
  boot, no manual `modprobe`); an ASA server's start log shows
  `---NTSYNC enabled: /dev/ntsync is available, Wine will use it---`
  (with `vm.max_map_count` 1048576).

- 2026-11-21 — Item 6, Lost Colony: stable since the per-server logging split
  and the NTSYNC/Wine update; its only restarts were for game patches and the
  port migrations (maintainer report). No idle crash since. Astraeos not yet
  reported, so item 6 stays open for it.

- 2026-11-07 — NTSYNC chain verified end-to-end on live server: kernel 6.18.58
  module loaded, `--device=/dev/ntsync`, `NTSYNC=1`, `WINENTSYNC=1`,
  `wine-11.0`, `ArkAscendedServer.exe` idle CPU as above.
- 2026-11-18: items 5 + 7 closed. All 13 live ASA templates aligned with
  `align-asa-templates.sh` (NTSYNC, `--shm-size=4g --stop-timeout=60`, Gen1
  ports 7772/27012, Scorched spelling, stale vars removed, Lily's Reusables
  removed, Auto Dino Wipes on Gen1) and recreated on the new image
  (`6b930a6` + `beb0b6b`). Verified: per-map logs (no more overlap in the
  Unraid log viewer), NTSYNC enabled, swap active, single quoted launch URL
  with RCON/autosave, save on stop (`SaveWorld: World Saved`), whole cluster
  up and joinable. Autosave interval check carried over as item 8.
