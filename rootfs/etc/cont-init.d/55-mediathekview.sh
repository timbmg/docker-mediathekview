#!/bin/sh

set -e # Exit immediately if a command exits with a non-zero status.
set -u # Treat unset variables as an error.

# Let the app write downloads to /output without recursively re-owning a
# host-mounted media folder.
take-ownership --not-recursive --skip-if-writable /output
