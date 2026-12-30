# Call of Duty 4: Modern Warfare (2007) server on Unraid

How to run a multiplayer server with [CoD4x](https://github.com/callofduty4x/CoD4x_Server),
the community-maintained server for the 2007 game. It uses CoD4x's official
image, `alexandercurl/cod4x-server`, with the bare template
[`templates/cod4x.xml`](../templates/cod4x.xml). It runs natively on Linux, so
no Wine and no image of our own are needed.

**Status (2026-12-28): not tested on Unraid yet.** See "First test".

## What you need

- Your own copy of the 2007 game. The image does not contain the game files.
  Modern Warfare Remastered is a different game and does not work.
- One port, `28962` in this template (UDP and TCP). CoD4x's usual port is
  `28960`; the template avoids it because `bo1-mp` uses it.

## Setup

1. Install the game on a PC, for example through Steam. In its folder
   (Steam: `steamapps/common/Call of Duty 4`) you need `main` and `zone`.
2. In the Unraid terminal, create the folders:

   ```bash
   mkdir -p /mnt/user/appdata/cod4x/main /mnt/user/appdata/cod4x/zone /mnt/user/appdata/cod4x/home
   ```

3. Copy every `.iwd` file from the game's `main` folder into `cod4x/main`,
   and everything inside `zone` (including the language folder, such as
   `english`) into `cod4x/zone`.
4. The server runs as user 1000 inside the container, so give it the folders:

   ```bash
   chown -R 1000:1000 /mnt/user/appdata/cod4x
   ```

5. Copy the template to
   `/boot/config/plugins/dockerMan/templates-user/my-cod4x.xml`, then Unraid →
   **Docker** → **Add Container**, choose it and **Apply**.
6. The first start creates `cod4x/main/server.cfg`. Edit it (next section) and
   restart the container.
7. For players outside your network, forward the port on your router.

## Settings: `server.cfg`

An example for a private server. Replace the name and both passwords:

```
set sv_hostname "My CoD4 server"
set g_password "<join password>"
set rcon_password "<at least 8 characters>"

// Modes: war (Team Deathmatch), dm, dom, koth, sab, sd
set g_gametype "war"

// Maps play from left to right, then start again.
set sv_mapRotation "gametype war map mp_crash map mp_backlot map mp_strike gametype dom map mp_crossfire map mp_vacant map mp_overgrown"

// 1 = shuffle the maps in the rotation
set sv_randomMapRotation "0"

// 1 = players can call votes, for example for another map
set g_allowVote "1"
```

- The port and player limit are not in this file. They are `net_port` and
  `sv_maxclients` in **Post Arguments** (Unraid's advanced view), because the
  server only reads them at startup. For another port, change `net_port` and
  the host and container ports of both port settings.
- To appear in CoD4x's public server list, create a token at
  <https://cod4master.cod4x.ovh/index.php?token_generator=true> and add
  `set sv_authtoken "<token>"`. Leave it out for a private server.

## Joining

Open the console in the game with the `~` key (it may need to be enabled in
the game's options) and enter the join password, then the address:

```
/password <join password>
```

```
/connect <server-ip>:28962
```

CoD4x offers its client update to players when they join. That update exists
for Windows only.

To control the server from inside the game, log in with
`/rcon login <rcon password>`. Then `/rcon map mp_crash` loads a map and
`/rcon map_rotate` goes to the next one.

## Updating and rollback

The template names one monthly version (`2026-12`). To update, edit the
container and change the tag in **Repository** to a newer one from
<https://hub.docker.com/r/alexandercurl/cod4x-server/tags>. To go back, put
the old tag back. Copy `server.cfg` somewhere safe first.

## Problems

| Log message | Fix |
|---|---|
| `ERROR: Call of Duty 4 game files not found.` | The `.iwd` or `.ff` files are missing or in the wrong folder (steps 1 and 3). The container restarts in a loop until this is fixed. |
| `WARNING: could not write ... (check volume permissions)` | Run the `chown` in step 4 again. |
| `Can not register server on the masterserver` | Expected without a token. |

## First test

- The log shows no `ERROR` or `WARNING: could not write` line, and a map loads.
- A player on your network joins with the Steam version of the game, and the
  CoD4x client update installs. This is not confirmed yet.
- The join password is needed.
- A player outside your network can join.
- Calling a vote changes the map, and the rotation continues after a match.
