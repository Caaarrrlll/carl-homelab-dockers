# Operations guide: setup, updates, rebuilds and rollback

Plain step-by-step procedures for running the images in this repository on
**Unraid**. They are written so that **anyone** can follow them: a person
reading this page, or any AI assistant or automation given this page as
instructions. Nothing here depends on a particular tool; where a command line
is optional, the web-page way is given first.

Where things happen:

| Place | What you do there |
|---|---|
| **GitHub** (the repository's web page → **Actions** tab) | Start builds, roll back image tags, see build results |
| **Docker Hub** (`hub.docker.com/r/caaarrrlll/<image>/tags`) | See which image versions (tags) exist |
| **Unraid web UI** → **Docker** tab | Add, update, stop and start containers |
| **Unraid terminal** (web UI, top right `>_`) | Only where a step says so |

Images in this repository:

| Image | Used for | Its own guide |
|---|---|---|
| `caaarrrlll/asa-wine` | ARK: Survival Ascended servers | [`images/games/asa-docker/README.md`](../images/games/asa-docker/README.md) |
| `caaarrrlll/fluxer-aio` | Fluxer chat server (**being replaced**, see below) | [`images/apps/fluxer-aio/README.md`](../images/apps/fluxer-aio/README.md) |

Fluxer itself now runs from **Fluxer's official image** (`ghcr.io/fluxerapp/fluxer`,
not built here) with the template `templates/fluxer.xml`: setup, backups,
updates and rollback in [`fluxer.md`](fluxer.md). fluxer-aio is retired once
that is in use (ROADMAP item 26).
| `caaarrrlll/wine-baseimage`, `caaarrrlll/debian-slim-baseimage` | Base images (not run directly) | — |

---

## 1. How and when images are built

Images are built **only** by GitHub Actions (workflow **Build and push
images**). Nobody builds them on their own computer. A build happens:

- **when a change is pushed** to the `main` branch (only the images whose
  files changed, plus the images built on top of them);
- **monthly**, on the 2nd at 04:23 UTC: everything built on Debian is
  rebuilt (Debian → Wine → ASA, and fluxer-aio) to pick up Debian security
  fixes;
- **when started by hand** (section 2).

A new build **never changes a running server by itself**. Containers on
Unraid keep their current image until someone updates them (section 3).

Every build is published under several **tags**, so older versions stay
available:

| Tag | Points at |
|---|---|
| `latest` | The newest build (what the Unraid templates use) |
| `previous` | The build that `latest` replaced (**one** step back only) |
| `YYYY-MM-DD` | The last build on that date, e.g. `2026-11-21` |
| `sha-<commit>` | The build from one exact commit, e.g. `sha-abc1234` |

The Debian base image uses the same tags with a `trixie-` prefix
(`trixie-latest`, `trixie-previous`, `trixie-2026-11-21`, …).

## 2. Rebuild images now (manual build)

Use this for an urgent security fix, or after changing settings that a
build needs.

1. GitHub → **Actions** → **Build and push images** → **Run workflow**.
2. Branch: `main`. Options:
   - **images:** `all` (default) rebuilds Debian → Wine → ASA and
     fluxer-aio; or name images, comma separated, e.g. `fluxer-aio` or
     `asa-wine`. Images built on a named one are rebuilt too (naming
     `wine-base` also rebuilds `asa-wine`). The names are in
     `.github/images.json`; the unused Fedora image builds only when named
     (`fedora-base`).
   - **dry_run:** tick it to only see which images would be built (shown in
     the run's summary), without building anything.
3. **Run workflow**, then wait until the run shows a green check (about
   10–30 minutes). A red cross means nothing usable was published for the
   failed image; the previous version is still on `latest`.

Command-line alternative (GitHub CLI, if installed and logged in):
`gh workflow run build-images.yml --ref main -f images=fluxer-aio`.

## 3. Update a running container on Unraid

1. Unraid → **Docker** tab.
2. Turn on **Advanced View** (switch at the top right).
3. On the container's row, click **force update**. (A plain *Check for
   Updates* sometimes reports "up to date" for a newer image; *force update*
   always pulls it.)
4. Wait for "Command finished successfully", then check the container's log
   (click its icon → **Logs**).

Image-specific rules:

- **ASA:** all ASA containers share one server install. **Stop all ASA
  containers first**, update them, then start them **one at a time**. Never
  update while a game update is pending. See the ASA README.
- **fluxer-aio:** Fluxer migrates its database when a new **Fluxer release**
  starts. The container backs up and validates the database **itself** before
  that happens; if the backup fails, Fluxer does not start and the log says
  why (fluxer-aio README, "Backups"). After the update the container should
  show **healthy** within 10 minutes; only then is the release recorded as
  good and old backups cleaned up.

## 4. Roll back to an earlier image

Use this when a new image misbehaves. Nothing needs to be built.

### 4a. Move `latest` back (all containers of that image)

1. GitHub → **Actions** → **Retag image** → **Run workflow**.
2. Fill in:
   - **Image:** the image name, e.g. `asa-wine` or `fluxer-aio`
   - **Source tag:** `previous` (one step back), or a date / `sha-` tag
     (see Docker Hub for the list)
   - **Target tag:** `latest`
3. Wait for the green check.
4. Update the containers on Unraid as in section 3 (ASA: stop all first).

**Important:** this lasts only until the **next build** of that image (the
next push to its files, or the **monthly rebuild on the 2nd**), which moves
`latest` forward again. To stay on the older version longer, also do 4b.

### 4b. Pin a container to one version

1. Unraid → **Docker** → click the container → **Edit**.
2. Change **Repository** from `caaarrrlll/<image>:latest` to a fixed tag,
   e.g. `caaarrrlll/asa-wine:2026-11-17`.
3. **Apply**. The container now stays on that version through every future
   build.
4. To follow new builds again later, change the Repository back to
   `…:latest` and **Apply**.

### 4c. What a rollback does not undo

- **Data is not rolled back.** Game saves, the shared ASA install and
  fluxer-aio's database and files stay as they are.
- **fluxer-aio across Fluxer releases:** if the newer release already
  migrated the database, an older image may not work with it. Restore the
  backup the container took before the update (fluxer-aio README,
  "Backups" → "Restore a backup") together with the older image.

## 5. Fluxer release updates

> **Changed 2026-12-01:** Fluxer no longer publishes the Compose bundle this
> workflow follows, so the **Fluxer release watch** is disabled and
> fluxer-aio gets no new Fluxer releases. With the official image, updating
> Fluxer is a tag change in the template: see [`fluxer.md`](fluxer.md),
> "Updating". The steps below only apply to fluxer-aio until it is retired.

New Fluxer releases arrive as a **pull request** on GitHub, opened by the
**Fluxer release watch** workflow (every Monday, or Actions → **Fluxer
release watch** → **Run workflow**). Nothing changes until it is merged.

1. Read the pull request: it lists the changed images and settings, and says
   whether its test build passed.
2. Nothing to back up by hand: the container backs up the database before
   the new release starts (keep your usual appdata backups).
3. **Merge** the pull request. This starts a fluxer-aio build (section 1).
4. When the build is green, update the container (section 3).
5. If it misbehaves: roll back (section 4) and restore the pre-update
   backup (4c).

## 6. Set up an image on Unraid (first time)

1. Copy the image's template from this repository's `templates/` folder
   (e.g. `templates/fluxer-aio.xml`) to the Unraid flash drive folder
   `/boot/config/plugins/dockerMan/templates-user/`, renamed to
   `my-<name>.xml`.
2. Unraid → **Docker** → **Add Container** → choose the template.
3. Fill in the settings the template marks as required. The image's README
   explains each one and any requirement outside the container (database,
   reverse proxy, router ports, host settings).
4. **Apply**, then watch the container's log for the first start.

The templates in this repository contain generic defaults only; keep your
own filled-in copies on your server.

## 7. When something looks wrong

- **Container log:** Unraid → Docker → container icon → **Logs**.
- **Health:** fluxer-aio shows *healthy* / *unhealthy* in the Docker tab; its
  log names the failing part.
- **Builds:** GitHub → Actions → the run → the red step shows the error.
- **fluxer-aio stops right after an update** with `pre-update backup
  FAILED … Fluxer was NOT started`: the database could not be backed up
  (Postgres down, wrong password, or a Postgres server newer than the
  image's backup client). Fix the cause and restart, or roll back the image.
  Nothing was migrated.
- **`CORRUPT` warning about a backup** in the fluxer-aio log: a kept backup
  changed on disk. It is kept and marked; check the disk, and take a new
  backup (`docker exec fluxer-aio fluxer-aio-backup`).
- **ASA container sleeps after `SteamCMD update failed again after the
  retry`:** the automatic `state is 0x6` fix (clear SteamCMD's `appcache`,
  then rename `steamapps`, each followed by a retry) did not help. Check the SteamCMD lines above it in the log (disk space,
  network), fix the cause and restart the container. The renamed
  `steamapps.bad-*` folder in the server files can be deleted after the next
  good start.
- **Monthly build not running:** GitHub pauses scheduled workflows in a
  repository with no activity for 60 days (it sends an email). Re-enable:
  Actions → **Build and push images** → **Enable workflow**.
