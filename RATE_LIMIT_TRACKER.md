# Rate Limit Tracker

Live checklist only. Completed tasks are moved to `RATE_LIMIT_TRACKER_HISTORY.md`.

**Maintenance rule:** when a task is confirmed complete, move its checklist
section to `RATE_LIMIT_TRACKER_HISTORY.md` (and its finished `ROADMAP.md` item
to `ROADMAP_HISTORY.md`) as part of the clean boundary. Don't let completed
sections pile up here.

Legend: `[ ]` pending · `[•]` in progress (list the files it touches) · `[✓]`
done and verified · `[✗]` dropped (say why) · `[⏳]` waiting on the maintainer
(live Unraid action or decision).

## ROADMAP 27: Black Ops 1 and Call of Duty 4 servers

Branch `bo1-servers`, pushed 2026-12-30 (maintainer). Not merged to `main`.

- [✓] 1. Image: one Dockerfile, two targets — touching:
  `images/games/bo1-docker/`
- [✓] 2. CI: `target` support, two images — touching: `.github/`
- [✓] 3. Templates and docs — touching: `templates/bo1-*.xml`, README,
  AGENTS, `docs/operations.md`, ROADMAP, HISTORY
- [✓] 4. Checks: `bash -n`, stubbed runs, planner, XML, redaction grep
- [✓] 5. DLC maps as comments in both configs; push the branch and build both
  images from it
  - CI run 52698022208 green (2026-12-30); both images public on Docker Hub
- [⏳] 5b. Maintainer: test both Black Ops servers on Unraid (steps in the image
  README, "First test")
- [✓] 6. Call of Duty 4: `templates/cod4x.xml` and `docs/cod4x.md` for CoD4x's
  official image (settings read from the image and its source; XML parses)
- [⏳] 7. Maintainer: test Call of Duty 4 on Unraid (`docs/cod4x.md`, "First
  test"); needs no commit, push or build
- [ ] 8. Black Ops map voting: add the steps to the image README, after the
  servers work (multiplayer: Resxt/Plutonium-T5-Scripts `mapvote`; zombies:
  ShepFX/T5-scripts `MapVote`; no licence, so link them, don't copy them)
