#!/bin/bash
# start.sh: container entrypoint (runs as root).
#
# Fixes the steam user's UID/GID, runs an optional user script, takes
# ownership of /serverdata, then starts start-server.sh as the steam user and
# waits. On `docker stop` (SIGTERM) the stop handler saves the world over RCON
# before the server and the session are ended.

# --- User and group ------------------------------------------------------------

echo "---Ensuring UID: ${UID} matches user---"
usermod -u ${UID} ${USER}

echo "---Ensuring GID: ${GID} matches user---"
if ! groupmod -g ${GID} ${USER} > /dev/null 2>&1; then
    :
fi
usermod -g ${GID} ${USER}

echo "---Setting umask to ${UMASK}---"
umask ${UMASK}

# --- Optional user script --------------------------------------------------------

echo "---Checking for optional scripts---"
if ! cp -f /opt/custom/user.sh /opt/scripts/start-user.sh > /dev/null 2>&1; then
    :
fi
if ! cp -f /opt/scripts/user.sh /opt/scripts/start-user.sh > /dev/null 2>&1; then
    :
fi

if [ -f /opt/scripts/start-user.sh ]; then
    echo "---Found optional script, executing---"
    if ! chmod -f +x /opt/scripts/start-user.sh; then
        :
    fi
    if ! /opt/scripts/start-user.sh; then
        echo "---Optional Script has thrown an Error---"
    fi
else
    echo "---No optional script found, continuing---"
fi

# --- Ownership -------------------------------------------------------------------

echo "---Taking ownership of data...---"
chown -R root:${GID} /opt/scripts
chmod -R 750 /opt/scripts

# Only touch files whose owner/group is wrong. All cluster containers share
# /serverdata/serverfiles, so a blanket chown -R would rewrite every file on
# every start of every server.
find "${DATA_DIR}" \
    \( ! -user "${UID}" -o ! -group "${GID}" \) \
    -exec chown "${UID}:${GID}" {} +

# --- Stop handler ----------------------------------------------------------------

echo "---Starting...---"
# Graceful stop: SaveWorld + DoExit over RCON (internal port, never mapped),
# falling back to SIGTERM. Must finish inside Docker's stop timeout
# (template: --stop-timeout=120): save <= 30 (+2) s + DoExit 5 (+2) s + exit
# wait ~15 (+3) s + SIGTERM wait ~5 (+3) s = about 65 s worst case.
if ! [[ "${RCON_PORT}" =~ ^[0-9]+$ ]]; then
    RCON_PORT=27020
fi

# rcon_cmd <timeout> <command>: one RCON command against the local server.
# -k 2: if rcon ignores the SIGTERM sent at the timeout (for example stuck on
# a connection the closing server never answers), kill it 2 s later, so the
# stop handler can never hang here (ROADMAP 25).
rcon_cmd() {
    timeout -k 2 "$1" rcon -a "127.0.0.1:${RCON_PORT}" -p "${SRV_ADMIN_PWD}" "$2" 2>&1
}

# Find the server by its full command line: under Wine the process name is not
# reliably "ArkAscendedServer.exe", so pidof can miss it.
#
# pgrep reads /proc/<pid>/cmdline, and Linux blocks that read while a process
# frees its memory at exit. ARK frees ~15 GB when it closes, so a plain pgrep
# could hang the stop handler until Docker killed the container (ROADMAP 25).
# Each call is capped at 2 s; a capped call prints "busy" (= still closing).
ark_pids() {
    local pids
    local rc

    pids="$(timeout -k 1 2 pgrep -f 'ArkAscendedServer\.exe')"
    rc=$?
    if [ "${rc}" -eq 124 ] || [ "${rc}" -eq 137 ]; then
        echo "busy"
        return
    fi
    if [ -n "${pids}" ]; then
        echo "${pids}"
    fi
}

# wait_for_exit <seconds>: wait until the server is gone, by the clock (each
# ark_pids call can take up to ~3 s). Returns 0 if it exited.
wait_for_exit() {
    local deadline=$((SECONDS + $1))

    while [ "${SECONDS}" -lt "${deadline}" ]; do
        if [ -z "$(ark_pids)" ]; then
            return 0
        fi
        sleep 1
    done
    if [ -z "$(ark_pids)" ]; then
        return 0
    fi
    return 1
}

term_handler() {
    echo "---Stop requested---"

    if [ -n "$(ark_pids)" ] && command -v rcon >/dev/null 2>&1; then
        echo "---Saving world via RCON...---"
        if OUT="$(rcon_cmd 30 SaveWorld)"; then
            echo "---SaveWorld: ${OUT}---"
            echo "---Sending DoExit---"
            if ! rcon_cmd 5 DoExit >/dev/null; then
                echo "---DoExit got no clean reply (normal while the server closes)---"
            fi
            echo "---Waiting up to 15 s for the server to exit---"
            WAIT_START=${SECONDS}
            if wait_for_exit 15; then
                echo "---Server exited after $((SECONDS - WAIT_START)) s---"
            fi
        else
            echo "---WARNING: RCON SaveWorld failed (${OUT}); stopping without a save---"
        fi
    elif [ -z "$(ark_pids)" ]; then
        echo "---WARNING: server process not found, nothing to save---"
    fi

    PIDS="$(ark_pids)"
    if [ "${PIDS}" = "busy" ]; then
        # The world is saved; the process is still freeing memory. Ending this
        # script ends the container, and the kernel stops what is left.
        echo "---Server still closing (process list busy), not waiting longer---"
    elif [ -n "${PIDS}" ]; then
        echo "---Server still running, sending SIGTERM---"
        kill -SIGTERM ${PIDS} 2>/dev/null
        if ! wait_for_exit 5; then
            echo "---Server did not exit after SIGTERM---"
        fi
    fi

    # Only now end the su session (start-server.sh and its log tail). Doing this
    # first, as before, could take the server down before it was saved.
    kill "${killpid}" 2>/dev/null
    echo "---Server stopped---"
    exit 143
}

# --- Start the server and wait -----------------------------------------------------

trap 'term_handler' SIGTERM
su ${USER} -c "/opt/scripts/start-server.sh" &
killpid="$!"
while true
do
    wait $killpid
    exit 0
done
