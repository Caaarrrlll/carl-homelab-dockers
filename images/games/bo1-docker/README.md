# Call of Duty: Black Ops servers on Plutonium (Unraid)

Dedicated servers for **Call of Duty: Black Ops** (T5) on
[Plutonium](https://plutonium.pw), run under Wine on Debian. One Dockerfile
makes two images:

| Image | Mode | Dockerfile target | Template |
|---|---|---|---|
| `caaarrrlll/bo1-mp:latest` | Multiplayer | `multiplayer` | [`templates/bo1-mp.xml`](../../../templates/bo1-mp.xml) |
| `caaarrrlll/bo1-zombies:latest` | Zombies | `zombies` | [`templates/bo1-zombies.xml`](../../../templates/bo1-zombies.xml) |

**Status (2026-12-28): not built or tested yet.** See "First test".

Image chain: `debian:trixie-slim` → `caaarrrlll/debian-slim-baseimage` →
`caaarrrlll/wine-baseimage` → these images.

## What you need

- Your own copy of Black Ops. The game files are not in the image and are not
  downloaded; every player needs the game and Plutonium too.
- A free Plutonium account and **one server key per server**, created at
  <https://platform.plutonium.pw/serverkeys> for Black Ops. The server name
  shown to players is set there as well.
- One UDP port per server, forwarded on your router.

## Setup

1. Install Black Ops through Steam on a PC and copy the whole game folder
   (`steamapps/common/Call of Duty Black Ops`) to the server, for example to
   `/mnt/user/appdata/bo1-gamefiles`. That folder must directly contain
   `main` and `zone`. Both servers can use the same copy.
2. Create a server key (see above).
3. Copy the template to `/boot/config/plugins/dockerMan/templates-user/` as
   `my-<Name>.xml`, then Unraid → **Docker** → **Add Container** and choose
   it.
4. Fill in the paths, the server key and a password, then **Apply**.
5. Watch the container's log. The first start downloads Plutonium and creates
   the Wine prefix.
6. Forward the port (UDP) on your router.
7. Join through the server browser in Plutonium. Plutonium does not support
   connecting to a Black Ops server directly by its IP address.

## Settings

| Variable | `bo1-mp` | `bo1-zombies` | Description |
|---|---|---|---|
| `SERVER_KEY` | empty | empty | Plutonium server key. Required. |
| `PORT` | `28960` | `28961` | UDP port. Host port, container port and `PORT` must be the same number. |
| `MAX_CLIENTS` | `18` | `4` | Player limit. |
| `SERVER_PASSWORD` | empty | empty | Join password (`g_password`). Empty = the config file decides. |
| `RCON_PASSWORD` | empty | empty | Remote control password. RCON uses the game port. Empty = the config file decides. |
| `CONFIG_FILE` | `dedicated.cfg` | `dedicated_sp.cfg` | Config file in `/data/plutonium/storage/t5/`. |
| `MOD` | empty | empty | Mod to load, e.g. `mods/my_mod`. |
| `UID` / `GID` | `99` / `100` | `99` / `100` | User and group the server runs as. |
| `UMASK` | `000` | `000` | umask for new files. |

`GAME_MODE` (`t5mp` / `t5sp`) is set by the image; don't change it. Passwords
may contain letters, digits and `_ . -` only.

| Path | Contents |
|---|---|
| `/gamefiles` | Your Black Ops install. Can be shared by all Black Ops servers. |
| `/data` | Plutonium, configs, logs and the Wine prefix. **One per server, never shared.** |

## Maps and game modes

Edit `plutonium/storage/t5/dedicated.cfg` (multiplayer) or
`dedicated_sp.cfg` (zombies) in the Data path and restart the container. The
container creates the file on the first start and never overwrites it; delete
it to get the default back. The defaults play Team Deathmatch on the base
game maps, and Kino der Toten and Five. The DLC maps are listed in the file as
comments, per pack, ready to copy into the rotation; every player needs the
DLC for them.

## Updates, restarts and stopping

- Plutonium is updated on every container start. If Plutonium releases an
  update and players can no longer join, restart the container.
- If the server exits, the container exits and Docker starts it again
  (`--restart=unless-stopped`). This is safe here because no two servers share
  a Plutonium folder.
- With a wrong setting or missing game files the container logs the reason
  and sleeps instead of restarting in a loop.
- Stopping ends the server at once; there is nothing to save.
- Image updates and rollback: [`docs/operations.md`](../../../docs/operations.md).

## First test

The images don't exist on Docker Hub until they are built. To build them from
the branch without touching any other image:

1. Push the branch `bo1-servers` to GitHub. This alone builds nothing.
2. GitHub → **Actions** → **Build and push images** → **Run workflow**.
   Branch: `bo1-servers`. **images:** `bo1-mp,bo1-zombies`.
3. When the run is green, follow "Setup" for one server, then the other.

Check, for each server:

- The log reaches `---Starting t5mp ...---` (or `t5sp`) and the server stays
  up, with no Wine error about TLS, GnuTLS or a missing DLL.
- It appears in the Plutonium server browser under the name set with the key.
- A player outside your network can join, and the map changes after a match.
- The join password is asked for. For zombies this is unconfirmed: the
  reference zombies config has no password setting.
- Stopping the container takes a few seconds, not Docker's full timeout.
