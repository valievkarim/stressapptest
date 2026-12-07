#!/bin/bash
# Build stressapptest .deb for Debian trixie (amd64).
# Usage: ./build-deb.sh [--output-dir DIR]
#   Native trixie: installs build-deps via apt (needs sudo) and runs dpkg-buildpackage.
#   Other hosts (e.g. macOS): builds inside docker debian:trixie-slim for linux/amd64.
set -euo pipefail
INVOKED_DIR="$(pwd)"
cd "$(dirname "$0")"

OUTPUT_DIR="../build-out"
while [ $# -gt 0 ]; do
  case "$1" in
    --output-dir=*) OUTPUT_DIR="${1#*=}"; shift ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    *) shift ;;
  esac
done
case "$OUTPUT_DIR" in
  /*) : ;;
  *) OUTPUT_DIR="$INVOKED_DIR/$OUTPUT_DIR" ;;
esac
mkdir -p "$OUTPUT_DIR"
OUTPUT_ABS="$(cd "$OUTPUT_DIR" && pwd)"

if grep -q 'VERSION_CODENAME=trixie' /etc/os-release 2>/dev/null && [ "$(uname -m)" = "x86_64" ]; then
  echo "==> Native trixie amd64 build"
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends build-essential debhelper autoconf automake libaio-dev dpkg-dev
  dpkg-buildpackage -us -uc -b
  mv ../*.deb "$OUTPUT_ABS"/
  echo "==> .deb in $OUTPUT_ABS:"
  ls -lh "$OUTPUT_ABS"/*.deb
  exit 0
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: not on trixie amd64 and docker not found. Run this script on trixie or install docker." >&2
  exit 1
fi

echo "==> Docker trixie amd64 build"
SRC_ABS="$(pwd)"
docker run --rm --platform linux/amd64 \
  -v "$SRC_ABS:/build/src:ro" \
  -v "$OUTPUT_ABS:/build/out" \
  debian:trixie-slim bash -c '
set -e
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends build-essential debhelper autoconf automake libaio-dev dpkg-dev ca-certificates
rm -rf /tmp/b && mkdir -p /tmp/b
cp -a /build/src /tmp/b/pkg
cd /tmp/b/pkg
dpkg-buildpackage -us -uc -b
ls -lh /tmp/b/*.deb
cp /tmp/b/*.deb /build/out/
'
echo "==> .deb in $OUTPUT_ABS:"
ls -lh "$OUTPUT_ABS"/*.deb
