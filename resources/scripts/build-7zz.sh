#!/bin/bash
set -euo pipefail

# The upstream Mac executable requires macOS 26. Build both slices from the same
# upstream release as the in-process archive library, targeting the app's minimum.
cd "$(dirname "$0")/../.."
SOURCE_SHA=cf967c98bca02a4b8b16375f441825a8e141362f14be1969bbec8e1ca0bff9dd
TARGET="${1:?missing macOS deployment target}"
CACHE="$PWD/.build/7zz/$SOURCE_SHA-$TARGET"
mkdir -p "$CACHE"
cd "$CACHE"
if [[ ! -f source.tar.xz ]]; then
    curl --fail --location --silent --show-error --retry 2 \
        https://github.com/ip7z/7zip/releases/download/26.02/7z2602-src.tar.xz -o source.download
    echo "$SOURCE_SHA  source.download" | shasum -a 256 -c -
    mv source.download source.tar.xz
fi
echo "$SOURCE_SHA  source.tar.xz" | shasum -a 256 -c -
if [[ ! -f executable.sha256 ]] || ! shasum -a 256 -c executable.sha256; then
    WORK=$(mktemp -d "$CACHE/source.XXXXXX")
    /usr/bin/tar -xf source.tar.xz -C "$WORK"
    (
        cd "$WORK/CPP/7zip/Bundles/Alone2"
        export MACOSX_DEPLOYMENT_TARGET="$TARGET"
        for ARCH in arm64 x64; do
            /usr/bin/make -s -j"$(sysctl -n hw.ncpu)" -f "../../cmpl_mac_$ARCH.mak"
        done
        /usr/bin/lipo -create b/m_arm64/7zz b/m_x64/7zz -output "$CACHE/7zz"
    )
    shasum -a 256 7zz > executable.sha256
fi
ARCHS=$(/usr/bin/lipo -archs 7zz)
[[ "$ARCHS" == "x86_64 arm64" || "$ARCHS" == "arm64 x86_64" ]] || {
    echo "Unexpected 7zz architectures $ARCHS" >&2
    exit 1
}
cp 7zz "$2"
