# syntax=docker/dockerfile:1

# Bumped automatically by .github/workflows/release.yml when upstream tags a
# new release. Override with --build-arg to build another version.
ARG MEDIATHEKVIEW_VERSION=15.0.0

# Download and verify the official Linux build. Runs on the build host's
# architecture, so multi-arch builds don't emulate this stage.
FROM --platform=$BUILDPLATFORM debian:13-slim AS download
ARG MEDIATHEKVIEW_VERSION
ARG TARGETARCH
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl librsvg2-bin \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) suffix=linux ;; \
      arm64) suffix=linux-aarch64 ;; \
      *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    file="MediathekView-${MEDIATHEKVIEW_VERSION}-${suffix}.tar.gz"; \
    url="https://download.mediathekview.de/stabil/$file"; \
    curl -fsSL -o "$file.sha512" "$url.SHA-512"; \
    # Missing files come back as an HTML page with status 200.
    grep -qE '^[0-9a-f]{128}' "$file.sha512" \
      || { echo "$file is not on the download server" >&2; exit 1; }; \
    curl -fsSL -o "$file" "$url"; \
    echo "$(awk '{print $1; exit}' "$file.sha512")  $file" | sha512sum -c -; \
    mkdir /opt/mediathekview; \
    tar -xzf "$file" -C /opt/mediathekview --strip-components=1; \
    rsvg-convert -w 512 -h 512 -o /tmp/icon.png /opt/mediathekview/MediathekView.svg

# Favicons for the web UI. The PNGs are architecture-independent, so this also
# runs natively. Keep this base image in sync with the final stage (Dependabot
# bumps both).
FROM --platform=$BUILDPLATFORM jlesage/baseimage-gui:debian-13-v4.14.0 AS icons
COPY --from=download /tmp/icon.png /tmp/icon.png
RUN install_app_icon.sh /tmp/icon.png

FROM jlesage/baseimage-gui:debian-13-v4.14.0
ARG MEDIATHEKVIEW_VERSION

# ffmpeg handles HLS downloads and VLC playback; MediathekView's first-run
# setup only offers its default settings when it finds both. xdg-user-dir is
# how it picks the default download folder (XDG_DOWNLOAD_DIR below). The
# X/font libraries are what the bundled JRE's AWT/Swing links against.
#
# The base image sets LANG=en_US.UTF-8 without generating that locale, which
# leaves Java unable to write file names with umlauts.
RUN add-pkg \
        ffmpeg \
        fontconfig \
        fonts-dejavu-core \
        libfreetype6 \
        libxext6 \
        libxi6 \
        libxrender1 \
        libxtst6 \
        locales \
        vlc \
        xdg-user-dirs \
 && sed-patch -E 's/^# ((en_US|de_DE|de_AT|de_CH)\.UTF-8 UTF-8)/\1/' /etc/locale.gen \
 && locale-gen \
 && mkdir -p /output

COPY --from=download /opt/mediathekview /opt/mediathekview
COPY --from=icons /opt/noVNC/app/images/icons /opt/noVNC/app/images/icons
COPY rootfs/ /

RUN set-cont-env APP_NAME "MediathekView" \
 && set-cont-env APP_VERSION "$MEDIATHEKVIEW_VERSION" \
 && set-cont-env XDG_DOWNLOAD_DIR "/output"
