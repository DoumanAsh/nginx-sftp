#!/bin/sh

set -eu

if [ $# -lt 1 ]; then
  echo "Usage: $0 <alpine-version> [arch] [output-dir]" >&2
  echo "Example: $0 3.24.4 x86_64 ." >&2
  exit 1
fi

VERSION="$1"
ARCH="${2:-x86_64}"
case "$ARCH" in \
    amd64) ARCH='x86_64' ;; \
    arm64) ARCH='aarch64' ;; \
esac; \

OUT_DIR="${3:-/tmp}"

# Extract major.minor (e.g., 3.24.4 -> v3.24)
BRANCH="v${VERSION%.*}"
BASE_URL="https://dl-cdn.alpinelinux.org/alpine/${BRANCH}/releases/${ARCH}"
FILE="alpine-minirootfs-${VERSION}-${ARCH}.tar.gz"

echo "Downloading ${FILE} from ${BASE_URL}..."
if command -v curl >/dev/null 2>&1; then
  curl -fL "${BASE_URL}/${FILE}" -o "${OUT_DIR}/${FILE}"
  curl -fL "${BASE_URL}/${FILE}.sha256" -o "${OUT_DIR}/${FILE}.sha256"
elif command -v wget >/dev/null 2>&1; then
  wget -q "${BASE_URL}/${FILE}" -O "${OUT_DIR}/${FILE}"
  wget -q "${BASE_URL}/${FILE}.sha256" -O "${OUT_DIR}/${FILE}.sha256"
else
  echo "Error: neither curl nor wget is installed." >&2
  exit 1
fi

# Verify SHA-256 checksum
(
  cd "$OUT_DIR"
  sha256sum -c "${FILE}.sha256"
)

echo "Saved to ${OUT_DIR}/${FILE}"
