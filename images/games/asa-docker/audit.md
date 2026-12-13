# Audit Log — SteamCMD / ARK: Survival Ascended

## Image

| Item | Value |
|---|---|
| Source repo | `Caaarrrlll/carl-homelab-dockers` (monorepo, renamed from `carl-gaming-dockers` 2026-11-18; imported from `Caaarrrlll/docker-steamcmd`) |
| Docker Hub image | `caaarrrlll/asa-wine:latest` |
| Base image | `caaarrrlll/wine-baseimage:latest` |
| Build context | `images/games/asa-docker/` |
| Game | ARK: Survival Ascended, app id `2430930` |
| Last audited | 2026-12-13 |

## Current snapshot

- Installs `lib32gcc-s1`, `lib32stdc++6`, `lib32z1`, `winbind`.
- Runs as user `steam` with configurable `UID`/`GID` (defaults `99`/`100`).
- Stores data in `/serverdata` (`steamcmd/`, `serverfiles/`).
- Defaults: map `TheIsland_WP`, ports `7777`/`27015`, `VALIDATE=false`,
  `DEBUG=0`, `NTSYNC=0`, `GB_FORCE_RESTART=0`, `LOG_PREFIX=""`,
  `GA_LOG_FILTER=1` (hides GameAnalytics debug lines from the container log).
- Per-server log: the server gets `-LOG=<LOG_PREFIX or MAP>-ShooterGame.log`
  (`LOG_PREFIX` trimmed; blank = map name) and the container follows it with
  `tail -F`; falls back to `ShooterGame.log` after 20 s. `GAME_PARAMS_EXTRA`
  is for ARK flags only; `-LOG=` there is unsupported.
- Server flags come only from `GAME_PARAMS_EXTRA` plus the
  map/session/cluster/mod/restart variables. There is no generic `GAME_PARAMS`.
- `VALIDATE` is a boolean string: only `true` runs SteamCMD `validate`.
- Unraid template: `templates/asa-wine.xml`, a bare template with generic
  defaults (`NTSYNC=0`, no mods, `/mnt/user/appdata/asa-serverfiles`); the
  maintainer's live templates are kept outside this repo.
- `GB_FORCE_RESTART` is always passed to the server as
  `-GBUsageToForceRestart=${GB_FORCE_RESTART}`; `0` (default) disables the
  forced restart.
- `start-server.sh` sets `ulimit -s 8192` before launching Wine.
- Permissions: Unraid style via `UMASK=000` (folders 777, files 666). `start.sh`
  only `chown`s files with the wrong owner/group; no recursive `chmod`
  (`DATA_PERM` removed).
- Launch arguments are built as a bash array (`ARK_ARGS`) and passed as
  `"${ARK_ARGS[@]}"`; the map/session URL is one argument, so server names and
  passwords may contain spaces (but not `?`).
- Template mounts a per-container tmpfs over the shared Wine prefix's
  `AppData/Local/GameAnalytics` (ARK usage statistics), so the servers
  don't share, corrupt or fill one database.
- Graceful stop: `start.sh` sends RCON `SaveWorld` then `DoExit` (via
  `gorcon/rcon-cli` 0.10.3, SHA-256 pinned in the Dockerfile), falling back to
  `SIGTERM`. RCON and autosave are set on the launch URL
  (`RCON_PORT=27020`, internal only; `AUTOSAVE_MINUTES=15`). The template sets
  `--stop-timeout=60`.
- Labels: `source` = this monorepo, `licenses` = MIT (`LICENSE` file added).
- Entrypoint `/opt/scripts/start.sh`; server logic in `start-server.sh`.
- Targets the Unraid Docker template format.

## Change log

| Date | Commit | Change | Notes |
|---|---|---|---|
| 2026-12-13 | _(this change)_ | `0x6` recovery: appcache step removed | Tested on Unraid 2026-12-13 (next game update): clearing SteamCMD's appcache did not fix `0x6` (retry failed the same way); the `steamapps` rename then installed ARK 101.26. The useless step is removed again (maintainer); recovery is rename + retry once, as in `a37de8f`. bash -n OK. |
| 2026-12-12 | `430400e` | `0x6` recovery: clear SteamCMD appcache first | **ROADMAP 22:** the first automatic recovery (2026-12-12) worked but needed a full verify and ~15 GB download; the manifest showed the same signature as 2026-12-05 (`0x6` on the first update after a fresh install). Now step 1 moves `STEAMCMD_DIR/appcache` to `appcache.bad-<date-time>` and retries; only if that still fails is `steamapps` renamed (step 2, unchanged). Simulated (cache fixes it: 2 runs, steamapps untouched; only rename fixes it: 3 runs; both fail: sleep mode); not yet tested on Unraid. |
| 2026-12-11 | `a37de8f` | SteamCMD lock + automatic `0x6` recovery | **ROADMAP 22:** `start-server.sh` takes an `flock` on `serverfiles/.steamcmd.lock` (wait up to 3600 s, else sleep mode) around the SteamCMD self-update and `app_update`, released before ARK starts. `app_update` output is also written to `/tmp/steamcmd-app-update.log`; on `Error! App '<id>' state is 0x6 after update job.` `steamapps` is renamed to `steamapps.bad-<date-time>` (older `steamapps.bad-*` removed) and the update runs once more; if that also ends in `state is 0x`, the container sleeps (lock kept) instead of starting ARK on old files. Fix chosen from the live occurrences on 2026-12-05 and 2026-12-11 (rename + retry worked; a stale SteamCMD cache was ruled out). Simulated with stub `steamcmd.sh`/`flock` (normal, 0x6 once, 0x6 twice, lock timeout). Also: the `start.sh` stop-handler comment now says `--stop-timeout=60`. |
| 2026-12-09 | `e252e5a` | Stop handler: no processes started after DoExit | `4bdfd2d` tested on Unraid (digest confirmed): still exit 137, but `---Still closing after 5 s---` was logged before the stall, so even starting `sleep 1` stalls while ARK frees its memory. The wait loop now pauses with the builtin `read -t 1` on a pipe opened once at container start (`pause_1s`); after DoExit only builtins run. Simulated with `sleep` and `pgrep` that block forever after DoExit: all cases exit 143; not yet tested on Unraid. |
| 2026-12-09 | `4bdfd2d` | Stop handler: no process scan after DoExit | `6a77bfc` tested on Unraid (digest confirmed): still exit 137 with the same last line, so the blocked `pgrep` is uninterruptible and `timeout` can't end it. The handler now notes ARK's PIDs once at the start of the stop and after DoExit only checks them with `kill -0` (`ark_alive`, no `/proc` reads); progress line every 5 s; SIGTERM only to the noted PIDs. Simulated with a `pgrep` that blocks forever after DoExit (called once, before DoExit; exits 3/16/20 s, all 143); not yet tested on Unraid. |
| 2026-12-09 | `6a77bfc` | Stop handler: cap `pgrep` | `988fc69` tested on Unraid: GameAnalytics filter works (0 debug lines), but the stop still ended in exit 137. Its log showed the hang is in `pgrep` (`ark_pids`) after DoExit: Linux blocks `/proc/<pid>/cmdline` reads while ARK frees its memory at exit. Now each `pgrep` is capped at 2 s (`timeout -k 1 2`, capped = "still closing"), waits are timed by the clock (`wait_for_exit`), and a still-busy process list after the wait no longer blocks the stop (world already saved). Simulated (blocked/normal/no exit: all exit 143); not yet tested on Unraid. |
| 2026-12-09 | `988fc69` | `GA_LOG_FILTER` toggle; stop handler fix | **ROADMAP 24:** new `GA_LOG_FILTER` (default `1`): `start-server.sh` passes the server's output and the followed log through `grep -v ' D Debug/GameAnalytics '`; `0` shows everything (Dockerfile, script, README, template, audit). **ROADMAP 25:** the stop handler stalled after `DoExit` and Docker force-killed the container (exit 137, seen twice); `rcon` now runs under `timeout -k 2`, and each step after `DoExit` is logged (wait, exit after N s). Stop-timeout comment updated to the template's 120 s. Simulated (stub `rcon` that ignores SIGTERM; filter on/off); not yet tested on Unraid. |
| 2026-11-22 | `4deb589` | Authors label | `org.opencontainers.image.authors` set to the GitHub username `Caaarrrlll` instead of an email address (privacy). Label only, no behaviour change; committed with `[skip ci]`, so it takes effect at the next build (monthly or manual). |
| 2026-11-21 | `ae4af3c` | Remove `xvfb` | Unused package (no script starts `Xvfb` or sets `DISPLAY`), removed for a smaller image (ROADMAP 9, part 2; item closed). No RAM effect. CI run 44912413172 green. **Tested on Unraid 2026-11-21 (maintainer):** no new warnings, server joinable, save on stop works. |
| 2026-11-21 | `7ce1b33` | Remove `screen` | Unused package (no script calls it), removed for a smaller image (ROADMAP 9, part 1); `xvfb` stays for a separate test. No RAM effect. First CI build since the reformat below (run 44911523820 green). **Tested on Unraid 2026-11-21 (maintainer):** no new errors in the start-up log, server joinable, save on stop works. This also confirms the reformatted scripts live. |
| 2026-11-21 | `a1df1be` | Code-style reformat | Dockerfile and `start.sh` / `start-server.sh` / `start-watchdog.sh` reformatted to the code-style standard (4-space indent, `if` blocks instead of `||`/`&&` shortcuts, split long lines; ARK launch URL assembled from pieces). No behaviour change: Dockerfile equivalence check; old vs new scripts produce identical transcripts in stubbed simulations (5 stop-handler scenarios with a real SIGTERM, 6 start-server scenarios incl. every Wine launch argument). Simulated, not tested on Unraid. |
| 2026-11-18 | `d862852` | template: bare, generic defaults | `templates/asa-wine.xml` no longer mirrors the maintainer's server: no share/script references, Server Files default `/mnt/user/appdata/asa-serverfiles`, Mod IDs empty, `NTSYNC` value `0` (matches the image default). README host-side examples use placeholder paths. No image change. |
| 2026-11-18 | `6a5d2ee` | source label → `carl-homelab-dockers` | Repo renamed on GitHub; `org.opencontainers.image.source` and the template URLs follow. Label-only, committed with `[skip ci]`: ships with the next real build (old URL redirects until then). |
| 2026-11-18 | `2d07cbf` | template: per-container tmpfs over GameAnalytics | Shared `WINE64/.../AppData/Local/GameAnalytics/<key>/ga.sqlite3` (6.7 MB) was corrupt + full (`malformed`, `db_too_large`), flooding every log. Template Extra Parameters add `--tmpfs /serverdata/serverfiles/WINE64/drive_c/users/steam/AppData/Local/GameAnalytics:rw,size=64m,mode=1777`; no image change. Rolled out with `asa-rollout.sh` + `align-asa-templates.sh` (network share). |
| 2026-11-17 | `6b930a6`, `beb0b6b` | add `GB_FORCE_RESTART` env flag; move `ulimit`; CI `no-cache` | `GB_FORCE_RESTART` (default `0`) passed as `-GBUsageToForceRestart=<value>`. Removed no-op `ulimit -n 2048` from the Dockerfile `RUN` (build-time limits don't persist); `start-server.sh` now sets `ulimit -s 8192` before `wine`. CI builds now use `pull: true` + `no-cache: true` for all images. Removed the unused `GAME_PARAMS` env and the duplicate `VALIDATE` declaration (now a single `VALIDATE=false`). README rewritten for the current ASA-only image (variables, volumes/ports, `ulimit` notes). Added placeholder Unraid template `templates/asa-wine.xml`. `max_map_count` warning now recommends `1048576` (matches host); minimum check stays `256000`. Template Extra Parameters now include `--shm-size=4g`; README documents it plus the host swapfile/User Script. These changes are attempts to stop idle crashes on Astraeos / Lost Colony. Permissions: removed `DATA_PERM` and the recursive `chmod 770` in `start-server.sh` (it made every file executable and mixed with the `UMASK=000` files ARK creates); `start.sh` now only `chown`s mismatched files instead of `chown -R` on the shared install; scripts are `chmod 750` at build time. New `LOG_PREFIX` env (blank = map name): adds `-LOG=<prefix>-ShooterGame.log` (verified on ASA 2026-11-17), waits for/tails that file with `tail -F` (survives log rotation), and falls back to `ShooterGame.log` if it never appears. Launch arguments built as a bash array (`ARK_ARGS`) instead of an unquoted string; literal quotes around `SessionName` dropped (the URL is one argument, Wine quotes it). Labels: `source` → monorepo, added `licenses=MIT` + `LICENSE`. CI rollback tags `YYYY-MM-DD` / `sha-<commit>`. Template: dropped the separate Cluster Files mapping, added rollback note, then aligned to the live cluster standard (privileged, `--restart=unless-stopped --shm-size=4g`, shared paths, ports 7760/27000, the shared cluster ID, base mods). Small fixes (ROADMAP item 10): `DEBUG` check is now a string compare (no error when empty/non-numeric); SteamCMD downloaded over HTTPS from `steamcdn-a.akamaihd.net`, with a clear message if the download fails, and paths use `STEAMCMD_DIR`; Dockerfile uses `COPY scripts/` instead of `ADD`. Save on stop (ROADMAP item 3): added `rcon` (gorcon/rcon-cli 0.10.3, SHA-256 verified at build), new `AUTOSAVE_MINUTES` (15) and `RCON_PORT` (27020) envs passed on the launch URL, `term_handler` now does SaveWorld → DoExit → SIGTERM fallback; template `--stop-timeout=60`. Fix after the first live stop test (2026-11-17, no save made): the trap killed the `su` session before `term_handler` ran, and `pidof ArkAscendedServer.exe` is unreliable under Wine. Now the trap runs `term_handler` first, the server is found with `pgrep -f`, the session is ended last, and waits are 30 + 5 + 15 + 5 s (≤ 55 s). Re-test passed on the live server (World Saved before stop). |
| 2026-11-07 | `29ef23f` | add `NTSYNC` env flag | `start-server.sh` checks `/dev/ntsync` when `NTSYNC=1`, exports `WINENTSYNC=1`, warns and falls back to ESync/FSync when the device is missing; default `0` (disabled). Host must `modprobe ntsync` and pass `--device=/dev/ntsync`. |
| 2026-08-09 | `6c282ba` | change validation | |
| 2026-08-09 | `8e3499d` | add steam validate | |
| 2026-07-25 | `f104ee0` | add xdg folder | |
| 2026-05-06 | `17bf1a6` | fix naming issue | |
| 2026-05-06 | `d9bf5f8` | server name glitch | |
| 2026-05-06 | `db9667e` | Merge pull request #1 | from `testing-ich-code` |
| 2026-05-06 | `b9ee5f6` | add debug option and split out cluster and mods | |
| 2026-05-06 | `a8db4a4` | cleanup validate | |
| 2026-05-06 | `5c6ba65` | cleanup of scripts and add more env params | |
| 2026-05-06 | `cd0912e` | fix wine64 | |
| 2026-05-06 | `cd24ab8` | ich shells with my base image | |
| 2026-05-04 | `4eda0cc` | ich code with my base image | |
| 2026-05-04 | `00d4980` | latest push | |
| 2026-04-28 | `7b72eaf` | add watchdog and make slight changes | |
| 2026-04-25 | `e119865` | add CA certs to ark container | |
| 2026-04-25 | `b0ccf3f` | refactor to own images | |

## Known issues / follow-ups

- **Exit code 137 after a stop is expected** (ROADMAP 25, closed
  2026-12-09): the container stalls while ARK frees its memory after the
  save; harmless. See the README "Stopping and saving".


- **Accepted:** default game passwords are baked into the Dockerfile
  (`SRV_PWD="Docker"`, `SRV_ADMIN_PWD="adminDocker"`). This image targets
  Unraid, whose template supplies both values at container creation, so the
  defaults are placeholders rather than usable credentials. Revisit if the
  image is ever offered outside Unraid.
- **Accepted:** with `DEBUG=1`, `start-server.sh` prints `SRV_PWD`,
  `SRV_ADMIN_PWD`, `LOGIN_CREDENTIALS`, and `ARK_RUN_STRING` (contains
  passwords) to the log. `DEBUG` defaults to `0`, and the log is only visible to
  someone already logged in to their own Unraid host. Do not enable `DEBUG=1`
  on a shared or publicly accessible system.
- **Accepted:** Steam credentials are passed to SteamCMD on the command line
  (visible in `ps` inside the container). Fine while the login is anonymous;
  revisit if a real Steam account is ever used.
- `NTSYNC=1` only helps when the host kernel provides the NTSYNC driver
  (Linux 6.14+, i.e. Unraid 7.3+ on the target host) **and** the device is
  passed to the container. Without it the container still starts and logs a
  fallback warning — by design, since NTSYNC is an optional performance
  feature.

## Audit checklist

- [ ] Base image tag still exists and builds.
- [ ] SteamCMD downloads and ARK app `2430930` updates successfully.
- [ ] `UID`/`GID` remapping works; file ownership on `/serverdata` is correct.
- [ ] Ports `7777`/`27015` and cluster/mod options behave as documented.
- [ ] `VALIDATE` logic matches the README.
- [ ] No default credentials or secret logging.
- [ ] No secrets or credentials added.
- [ ] `org.opencontainers.image.*` labels are correct.
- [ ] README matches actual behavior.
- [ ] Image builds and pushes successfully.
- [ ] This log is updated with the date, commit, and change summary.
