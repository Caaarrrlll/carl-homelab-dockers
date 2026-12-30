# Call of Duty: Black Ops (T5) dedicated servers on Plutonium, under Wine.
#
# One Dockerfile, two images: the targets "multiplayer" (bo1-mp) and
# "zombies" (bo1-zombies) at the end differ only in their defaults.
FROM caaarrrlll/wine-baseimage:latest AS common

# --- Labels ------------------------------------------------------------------
LABEL org.opencontainers.image.authors="Caaarrrlll"
LABEL org.opencontainers.image.source="https://github.com/Caaarrrlll/carl-homelab-dockers"
LABEL org.opencontainers.image.licenses="MIT"

# --- Packages ------------------------------------------------------------------
# GnuTLS (Wine's TLS and crypto) and FreeType are only "recommended" by the
# Wine packages, so the Wine base image doesn't have them. The server is a
# 32-bit program, so it needs the i386 versions. Xvfb is a virtual display.
RUN apt-get update \
    && apt-get -y install --no-install-recommends \
        libfreetype6 \
        libfreetype6:i386 \
        libgnutls30t64 \
        libgnutls30t64:i386 \
        xvfb \
    && rm -rf /var/lib/apt/lists/*

# --- Plutonium updater -----------------------------------------------------------
# mxve/plutonium-updater.rs downloads and updates Plutonium on every start.
# Pinned version + SHA-256 (calculated from the release file on 2026-12-28;
# the project publishes no checksums). The --help call checks that it runs.
ARG UPDATER_VERSION=0.4.5
ARG UPDATER_SHA256=7c956d404c0628f7cbaadad476a9f20c8237efc0dde48ec2487456d8ca6e9cf4
RUN wget -qO /tmp/updater.tgz \
        "https://github.com/mxve/plutonium-updater.rs/releases/download/v${UPDATER_VERSION}/plutonium-updater-x86_64-unknown-linux-gnu.tar.gz" \
    && echo "${UPDATER_SHA256}  /tmp/updater.tgz" | sha256sum -c - \
    && tar -xzf /tmp/updater.tgz -C /usr/local/bin plutonium-updater \
    && chown root:root /usr/local/bin/plutonium-updater \
    && chmod 0755 /usr/local/bin/plutonium-updater \
    && rm /tmp/updater.tgz \
    && plutonium-updater --help > /dev/null

# --- Server defaults (Unraid template variables) -------------------------------
ENV SERVER_KEY="" \
    SERVER_PASSWORD="" \
    RCON_PASSWORD="" \
    MOD=""

# --- User and permissions ------------------------------------------------------
ENV UMASK=000 \
    UID=99 \
    GID=100

# /tmp/.X11-unix must exist up front: Xvfb runs as a normal user and can't
# create it with the right owner.
RUN useradd --create-home --shell /bin/bash bo1 \
    && mkdir /data /gamefiles \
    && mkdir -m 1777 /tmp/.X11-unix

# --- Scripts and start ---------------------------------------------------------
COPY config/ /opt/config/
COPY scripts/ /opt/scripts/
RUN chmod -R a+rX /opt/config /opt/scripts \
    && chmod a+x /opt/scripts/*.sh

ENTRYPOINT ["/opt/scripts/start.sh"]

# --- Image: bo1-mp ---------------------------------------------------------------
FROM common AS multiplayer
ENV GAME_MODE="t5mp" \
    CONFIG_FILE="dedicated.cfg" \
    PORT=28960 \
    MAX_CLIENTS=18

# --- Image: bo1-zombies ----------------------------------------------------------
FROM common AS zombies
ENV GAME_MODE="t5sp" \
    CONFIG_FILE="dedicated_sp.cfg" \
    PORT=28961 \
    MAX_CLIENTS=4
