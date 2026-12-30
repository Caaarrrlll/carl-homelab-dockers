#!/bin/bash
# start.sh: container entrypoint (runs as root).
#
# Applies UID, GID and UMASK, takes ownership of /data, then replaces itself
# with start-server.sh running as that user.

# --- User and permissions --------------------------------------------------------

echo "---Running as UID ${UID}, GID ${GID}, umask ${UMASK}---"
usermod -o -u "${UID}" bo1
umask "${UMASK}"

# Only touch files whose owner or group is wrong. The game files are the
# user's own copy and are left alone.
find /data \
    \( ! -user "${UID}" -o ! -group "${GID}" \) \
    -exec chown -h "${UID}:${GID}" {} +

# --- Start the server ------------------------------------------------------------

export HOME=/home/bo1
export USER=bo1
exec setpriv \
    --reuid="${UID}" \
    --regid="${GID}" \
    --clear-groups \
    /opt/scripts/start-server.sh
