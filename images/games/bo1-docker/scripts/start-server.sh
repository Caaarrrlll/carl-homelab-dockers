#!/bin/bash
# start-server.sh: runs as the bo1 user (started by start.sh).
#
# Checks the settings and game files, updates Plutonium, prepares the Wine
# prefix and runs the server. When the server exits, the container exits and
# Docker's restart policy starts it again. Unlike the ASA servers this is
# safe, because every container has its own Plutonium folder.

PLUTONIUM_DIR="/data/plutonium"
CONFIG_DIR="${PLUTONIUM_DIR}/storage/t5"
BOOTSTRAPPER="bin/plutonium-bootstrapper-win32.exe"

export WINEPREFIX="/data/wine"
export WINEARCH=win64
export WINEDEBUG=fixme-all
export WINEDLLOVERRIDES="mscoree,mshtml="
export DISPLAY=:0

# --- Stop handler ------------------------------------------------------------------

# There is no world to save, so a stop just ends everything in the prefix.
stop_server() {
    echo "---Stop requested---"
    if [ -d "${WINEPREFIX}" ]; then
        wineserver -k
    fi
    echo "---Server stopped---"
    exit 0
}
trap stop_server SIGTERM SIGINT

# fail <message>: log the problem and sleep, so that a wrong setting doesn't
# become a restart loop.
fail() {
    echo "---ERROR: $1---"
    echo "---Fix this and restart the container. Sleeping---"
    sleep infinity &
    wait $!
    exit 1
}

# --- Settings ------------------------------------------------------------------------

if [ -z "${SERVER_KEY}" ]; then
    fail "SERVER_KEY is empty. Create a key at https://platform.plutonium.pw/serverkeys"
fi
if ! [[ "${PORT}" =~ ^[0-9]+$ ]]; then
    fail "PORT must be a number, not '${PORT}'"
fi
if ! [[ "${MAX_CLIENTS}" =~ ^[0-9]+$ ]]; then
    fail "MAX_CLIENTS must be a number, not '${MAX_CLIENTS}'"
fi
if ! [[ "${CONFIG_FILE}" =~ ^[A-Za-z0-9_.-]+$ ]]; then
    fail "CONFIG_FILE must be a plain file name, not '${CONFIG_FILE}'"
fi

# The game splits its command line at spaces, quotes, ';' and '+'.
SAFE_TEXT='^[A-Za-z0-9_.-]*$'
if ! [[ "${SERVER_PASSWORD}" =~ ${SAFE_TEXT} ]]; then
    fail "SERVER_PASSWORD may only contain letters, digits and _ . -"
fi
if ! [[ "${RCON_PASSWORD}" =~ ${SAFE_TEXT} ]]; then
    fail "RCON_PASSWORD may only contain letters, digits and _ . -"
fi

# --- Game files ------------------------------------------------------------------------

if [ ! -r /gamefiles/main/iw_00.iwd ] || [ ! -d /gamefiles/zone ]; then
    fail "No readable Black Ops files in /gamefiles (needs main/iw_00.iwd and zone/)"
fi

# --- Plutonium ---------------------------------------------------------------------------

echo "---Updating Plutonium---"
mkdir -p "${PLUTONIUM_DIR}"
if ! plutonium-updater --no-color -d "${PLUTONIUM_DIR}"; then
    echo "---WARNING: the Plutonium update failed---"
fi
if [ ! -f "${PLUTONIUM_DIR}/${BOOTSTRAPPER}" ]; then
    fail "Plutonium is not installed (${BOOTSTRAPPER} is missing)"
fi

# --- Server config ------------------------------------------------------------------------

mkdir -p "${CONFIG_DIR}"
if [ ! -f "${CONFIG_DIR}/${CONFIG_FILE}" ]; then
    if [ ! -f "/opt/config/${CONFIG_FILE}" ]; then
        fail "${CONFIG_FILE} does not exist in plutonium/storage/t5"
    fi
    echo "---Creating the default ${CONFIG_FILE}---"
    cp "/opt/config/${CONFIG_FILE}" "${CONFIG_DIR}/${CONFIG_FILE}"
fi

# --- Virtual display and Wine prefix ---------------------------------------------------------

# A lock left behind by the previous run would stop Xvfb from starting.
rm -f /tmp/.X0-lock /tmp/.X11-unix/X0
Xvfb :0 -screen 0 1024x768x16 -nolisten tcp &
for _ in {1..20}; do
    if [ -S /tmp/.X11-unix/X0 ]; then
        break
    fi
    sleep 0.5
done

echo "---Preparing the Wine prefix---"
wineboot --update
wineserver -w

# --- Start -------------------------------------------------------------------------------------

# Settings after +exec win over the same settings in the config file. Empty
# ones are left out, so the config file decides.
SERVER_ARGS=(
    "${GAME_MODE}"
    /gamefiles
    -dedicated
    +set key "${SERVER_KEY}"
)
if [ -n "${MOD}" ]; then
    SERVER_ARGS+=(+set fs_game "${MOD}")
fi
SERVER_ARGS+=(
    +exec "${CONFIG_FILE}"
    +set net_port "${PORT}"
    +set sv_maxclients "${MAX_CLIENTS}"
)
if [ -n "${SERVER_PASSWORD}" ]; then
    SERVER_ARGS+=(+set g_password "${SERVER_PASSWORD}")
fi
if [ -n "${RCON_PASSWORD}" ]; then
    SERVER_ARGS+=(+set rcon_password "${RCON_PASSWORD}")
fi
SERVER_ARGS+=(+map_rotate)

echo "---Starting ${GAME_MODE} with ${CONFIG_FILE} on UDP port ${PORT}---"
cd "${PLUTONIUM_DIR}" || fail "Can't open ${PLUTONIUM_DIR}"
wine "${BOOTSTRAPPER}" "${SERVER_ARGS[@]}" &
wait $!
EXIT_CODE=$?

echo "---Server exited with code ${EXIT_CODE}---"
exit "${EXIT_CODE}"
