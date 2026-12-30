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
| `caaarrrlll/bo1-mp`, `caaarrrlll/bo1-zombies` | Call of Duty: Black Ops servers (multiplayer, zombies) | [`images/games/bo1-docker/README.md`](../images/games/bo1-docker/README.md) |
| `caaarrrlll/wine-baseimage`, `caaarrrlll/debian-slim-baseimage` | Base images (not run directly) | — |

Apps that run from an upstream image have only a template here; their
procedures are in their own guide. **Call of Duty 4** (2007) runs from
CoD4x's official image with `templates/cod4x.xml`: see
[`cod4x.md`](cod4x.md). **Fluxer** runs from Fluxer's official
image (`ghcr.io/fluxerapp/fluxer`, not built here) with
`templates/fluxer.xml`: setup, backups, updates and rollback in
[`fluxer.md`](fluxer.md). (The former `caaarrrlll/fluxer-aio` image was
retired on 2026-12-13.)

---

## 1. How and when images are built

Images are built **only** by GitHub Actions (workflow **Build and push
images**). Nobody builds them on their own computer. A build happens:

- **when a change is pushed** to the `main` branch (only the images whose
  files changed, plus the images built on top of them);
- **monthly**, on the 2nd at 04:23 UTC: everything built on Debian is
  rebuilt (Debian → Wine → games) to pick up Debian security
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
   - **images:** `all` (default) rebuilds Debian → Wine → games; or name
     images, comma separated, e.g. `asa-wine`. Images built on a named one are rebuilt too (naming
     `wine-base` also rebuilds the game images). The names are in
     `.github/images.json`; the unused Fedora image builds only when named
     (`fedora-base`).
   - **dry_run:** tick it to only see which images would be built (shown in
     the run's summary), without building anything.
3. **Run workflow**, then wait until the run shows a green check (about
   10–30 minutes). A red cross means nothing usable was published for the
   failed image; the previous version is still on `latest`.

Command-line alternative (GitHub CLI, if installed and logged in):
`gh workflow run build-images.yml --ref main -f images=asa-wine`.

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
- **Black Ops:** each container updates Plutonium itself on every start and
  can be updated on its own, in any order.
- **Fluxer:** updating is a version change in its template, with a backup
  first: see [`fluxer.md`](fluxer.md), "Updating".

## 4. Roll back to an earlier image

Use this when a new image misbehaves. Nothing needs to be built.

### 4a. Move `latest` back (all containers of that image)

1. GitHub → **Actions** → **Retag image** → **Run workflow**.
2. Fill in:
   - **Image:** the image name, e.g. `asa-wine`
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

- **Data is not rolled back.** Game saves and the shared ASA install stay as
  they are. (Fluxer has its own rollback with backups: [`fluxer.md`](fluxer.md).)

## 5. Fluxer updates

Fluxer is not built here any more: it runs from Fluxer's official image,
and an update is a version change in its template, with a backup first.
Steps in [`fluxer.md`](fluxer.md), "Updating" and "Rollback". (Until
2026-12-13 a **Fluxer release watch** workflow opened pull requests for the
retired fluxer-aio image; it was removed.)

## 6. Set up an image on Unraid (first time)

1. Copy the image's template from this repository's `templates/` folder
   (e.g. `templates/asa-wine.xml`) to the Unraid flash drive folder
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
- **Health:** containers with a health check (e.g. Fluxer) show *healthy* /
  *unhealthy* in the Docker tab.
- **Builds:** GitHub → Actions → the run → the red step shows the error.
- **ASA container sleeps after `SteamCMD update failed again after the
  retry`:** the automatic `state is 0x6` fix (rename `steamapps`, retry once)
  did not help. Check the SteamCMD lines above it in the log (disk space,
  network), fix the cause and restart the container. The renamed
  `steamapps.bad-*` folder in the server files can be deleted after the next
  good start.
- **Monthly build not running:** GitHub pauses scheduled workflows in a
  repository with no activity for 60 days (it sends an email). Re-enable:
  Actions → **Build and push images** → **Enable workflow**.
