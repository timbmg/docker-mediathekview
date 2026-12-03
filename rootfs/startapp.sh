#!/bin/sh
set -u

# HOME is /config, so settings (~/.mediathek3), the film list and Java prefs
# all persist in the /config volume.
cd /opt/mediathekview
exec ./MediathekView "$@"
