# Housekeeping

Open **verification work on the running system**. Items 1–4 come from the
NTSYNC / Wine 11 migration (`docs/history/2026-11-07-ntsync-wine11.md`,
closed 2026-11-07); items 5–6 from the 2026-11-17 ASA cleanup (see
`HISTORY.md`). Nothing here needs a code change until an item is confirmed or
discarded. Code/doc work to do later lives in `ROADMAP.md`.

| # | Item | Status | Notes |
|---|---|---|---|
| 3 | Fedora base image re-activation | **parked** | `images/systems/fedora-base` is unused and opt-in in CI (`.github/images.json`: built only when named or its files change). Re-enable when a workload actually needs it (see AGENTS.md note). |

## Record

When an item is confirmed, note the date and result below (and delete it from
the table):

- 2026-12-01 — Item 2, CPU under load (closed): Lost Colony shows 3.1–3.4 %
  in Unraid's Docker tab when idle and has not gone past 4 % while being
  played (maintainer). Unraid shows % of the **whole** CPU; `docker stats`
  shows % of **one** core: at the same time it read ~100 % for Lost Colony
  (about one core, the game's main loop) and ~58 % for Astraeos shortly
  after its restart. So an idle server uses about one core and play adds
  little. (The 2026-11-07 "2.7–2.9 % of one core" reference was most likely
  the Unraid figure, i.e. of the whole CPU.) Memory at the same time:
  Lost Colony 16.0 GiB, Astraeos 20.4 GiB. Verified on Unraid via read-only
  access (`stats`). "Full load" for this cluster is at most 6 players (the
  maintainer's group; 4 at once so far), so this is enough; reopen only if a
  server lags.

- 2026-12-01 — Item 6, idle-crash fixes confirmed on Astraeos too (item
  closed): up from 2026-11-27 15:13 UTC to 2026-12-01 16:58 UTC (~98 h) with
  no crash, then restarted (for a save revert after a player's client-side
  crash) and booted cleanly: `has successfully started!`, `Full Startup:
  133.86 seconds`, no SteamCMD error. Verified on Unraid via read-only
  access. (The stop before it was force-killed after a successful save:
  ROADMAP 25.)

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
