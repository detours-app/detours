#!/bin/bash
set -e

cd "$(dirname "$0")/../.."

# Read version from single source of truth
VERSION=$(cat VERSION)

APP_NAME="Detours"
APP_BUNDLE_ID="com.detours.app"
APP_DIR=".build/app/Detours.app"
SERVER_DIR="resources/Servers"
LINUX_SERVER_HASH_FILE="$SERVER_DIR/.cache-hash-linux"
DARWIN_SERVER_HASH_FILE="$SERVER_DIR/.cache-hash-darwin"
LINUX_SERVER_BINARY="$SERVER_DIR/detours-server-x86_64-linux"
DARWIN_SERVER_BINARY="$SERVER_DIR/detours-server-x86_64-darwin"
PREVIEW_ASSETS_DIR="resources/PreviewAssets"
APP_ICON_NAME="Detours"
ACCENT_COLOR_NAME="AccentColor"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
DIMMED='\033[38;5;245m'
NC='\033[0m'

log_info() { echo -e "${DIMMED}INFO  $1${NC}" >&2; }
log_ok()   { echo -e "${GREEN}OK    $1${NC}" >&2; }
log_error() { echo -e "${RED}ERROR $1${NC}" >&2; }

send_quit_request() {
    osascript -e "tell application id \"$APP_BUNDLE_ID\" to quit" >/dev/null 2>&1 &
    local quit_pid=$!

    for _ in {1..50}; do
        if ! kill -0 "$quit_pid" >/dev/null 2>&1; then
            wait "$quit_pid" || true
            return
        fi
        sleep 0.1
    done

    log_info "Quit request timed out"
    kill "$quit_pid" >/dev/null 2>&1 || true
    wait "$quit_pid" >/dev/null 2>&1 || true
}

force_quit_running_instance() {
    log_info "Force quit running instance"
    pkill -x "$APP_NAME" >/dev/null 2>&1 || true
    for _ in {1..50}; do
        if ! pgrep -x "$APP_NAME" >/dev/null 2>&1; then
            log_ok "Force quit complete"
            return
        fi
        sleep 0.1
    done

    pkill -9 -x "$APP_NAME" >/dev/null 2>&1 || true
    for _ in {1..50}; do
        if ! pgrep -x "$APP_NAME" >/dev/null 2>&1; then
            log_ok "Force quit complete"
            return
        fi
        sleep 0.1
    done
}

check_preview_assets() {
    local required=(
        "$PREVIEW_ASSETS_DIR/manifest.json"
        "$PREVIEW_ASSETS_DIR/vendor/markdown-it.min.js"
        "$PREVIEW_ASSETS_DIR/vendor/dompurify.min.js"
        "$PREVIEW_ASSETS_DIR/vendor/highlight.min.js"
        "$PREVIEW_ASSETS_DIR/vendor/highlight-github.min.css"
        "$PREVIEW_ASSETS_DIR/vendor/highlight-github-dark.min.css"
        "$PREVIEW_ASSETS_DIR/vendor/LICENSE.markdown-it.txt"
        "$PREVIEW_ASSETS_DIR/vendor/LICENSE.dompurify.txt"
        "$PREVIEW_ASSETS_DIR/vendor/LICENSE.highlight.js.txt"
        "$PREVIEW_ASSETS_DIR/detours/markdown-renderer.js"
        "$PREVIEW_ASSETS_DIR/detours/preview-runtime.js"
        "$PREVIEW_ASSETS_DIR/detours/preview-lazy.js"
        "$PREVIEW_ASSETS_DIR/detours/preview.css"
    )
    for path in "${required[@]}"; do
        if [ ! -f "$path" ]; then
            log_error "Missing preview asset: $path"
            exit 1
        fi
    done
}

require_plist_value() {
    local ACTUAL_VALUE
    ACTUAL_VALUE="$(/usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null)" || {
        log_error "$1 has no $2"
        exit 1
    }
    if [ "$ACTUAL_VALUE" != "$3" ]; then
        log_error "$1 has $2 = $ACTUAL_VALUE, expected $3"
        exit 1
    fi
}

# Parse arguments
BUILD_CONFIG="release"
UNIVERSAL=false
NO_INSTALL=false
SCREENSHOT_FIXTURES=false
for arg in "$@"; do
    case $arg in
        --debug)
            BUILD_CONFIG="debug"
            ;;
        --universal)
            UNIVERSAL=true
            ;;
        --no-install)
            NO_INSTALL=true
            ;;
        --screenshot-fixtures)
            SCREENSHOT_FIXTURES=true
            ;;
    esac
done

echo "DETOURS BUILD" >&2
echo "-------------" >&2

if [ "$SCREENSHOT_FIXTURES" = true ]; then
    export DETOURS_SCREENSHOT_FIXTURES=1
    log_info "Screenshot fixtures enabled"
else
    unset DETOURS_SCREENSHOT_FIXTURES
fi

log_info "Check preview assets"
check_preview_assets
log_ok "Preview assets ready"

resources/scripts/build-pdftotext.sh

# Build helper binaries when server sources changed.
if [ -d src/Server ]; then
    log_info "Check remote helper cache"
    SERVER_HASH="$(resources/scripts/server-cache-hash.sh)"
    CACHED_LINUX_SERVER_HASH=""
    CACHED_DARWIN_SERVER_HASH=""
    if [ -f "$LINUX_SERVER_HASH_FILE" ]; then
        CACHED_LINUX_SERVER_HASH="$(cat "$LINUX_SERVER_HASH_FILE")"
    fi
    if [ -f "$DARWIN_SERVER_HASH_FILE" ]; then
        CACHED_DARWIN_SERVER_HASH="$(cat "$DARWIN_SERVER_HASH_FILE")"
    fi

    if [ "$SERVER_HASH" != "$CACHED_LINUX_SERVER_HASH" ] || [ ! -f "$LINUX_SERVER_BINARY" ]; then
        log_info "Rebuild Linux helper"
        if ! resources/scripts/build-server-linux.sh; then
            log_error "devtest is unreachable or the Linux helper rebuild failed"
            log_error "Cannot ship without $LINUX_SERVER_BINARY"
            exit 1
        fi
    fi

    if [ "$SERVER_HASH" != "$CACHED_DARWIN_SERVER_HASH" ] || [ ! -f "$DARWIN_SERVER_BINARY" ]; then
        log_info "Rebuild Intel macOS helper"
        if ! resources/scripts/build-server-darwin.sh; then
            log_error "Intel macOS helper rebuild failed"
            log_error "Cannot ship without $DARWIN_SERVER_BINARY"
            exit 1
        fi
    fi

    for helper in "$LINUX_SERVER_BINARY" "$DARWIN_SERVER_BINARY"; do
        if [ ! -f "$helper" ]; then
            log_error "Missing $helper"
            exit 1
        fi
    done
    log_ok "Remote helpers ready"
fi

if [ -d src/Server ]; then
    for helper in "$LINUX_SERVER_BINARY" "$DARWIN_SERVER_BINARY"; do
        if [ ! -f "$helper" ]; then
            log_error "Missing $helper"
            exit 1
        fi
    done
    for hash_file in "$LINUX_SERVER_HASH_FILE" "$DARWIN_SERVER_HASH_FILE"; do
        if [ ! -f "$hash_file" ]; then
            log_error "Missing $hash_file"
            exit 1
        fi
    done
fi

# Check if running (only relevant when we will overwrite the installed app)
if [ "$UNIVERSAL" = true ] || [ "$NO_INSTALL" = true ]; then
    log_info "Distribution build: leaving any running instance untouched"
elif pgrep -x "$APP_NAME" >/dev/null 2>&1; then
    log_info "Quit running instance"
    send_quit_request
    for _ in {1..50}; do
        if ! pgrep -x "$APP_NAME" >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
    if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
        if [ "${DETOURS_BUILD_FORCE_QUIT:-}" = "1" ]; then
            force_quit_running_instance
        fi
    fi
    if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
        log_error "Detours is still running; refusing to overwrite"
        exit 1
    fi
    log_ok "Quit complete"
else
    log_ok "Not running"
fi

# Build
BUILD_ARGS=(-c "$BUILD_CONFIG")
# Xcode 27's SwiftPM stamps the binary's SDK version with the deployment target
# instead of the SDK it built against, so AppKit runs Detours with macOS 14
# linked-on behaviour. Stamp the real SDK and keep the deployment target.
DEPLOYMENT_TARGET="$(sed -n 's/.*\.macOS(\.v\([0-9][0-9]*\)).*/\1/p' Package.swift)"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
[ -n "$DEPLOYMENT_TARGET" ] && [ -n "$SDK_VERSION" ] || { log_error "Could not read the deployment target or SDK version"; exit 1; }
BUILD_ARGS+=(-Xlinker -platform_version -Xlinker macos -Xlinker "$DEPLOYMENT_TARGET.0" -Xlinker "$SDK_VERSION")
if [ "$UNIVERSAL" = true ]; then
    log_info "Swift build ($BUILD_CONFIG, universal arm64+x86_64)"
    # Build only the app. Building every product universally makes SwiftPM warn that
    # x86_64 is deprecated for a macOS 27 deployment target, although every shipped
    # binary targets macOS 14. The bundled Mac helper comes from build-server-darwin.sh,
    # and qualification uses the native build's tools.
    BUILD_ARGS+=(--arch arm64 --arch x86_64 --product Detours)
else
    log_info "Swift build ($BUILD_CONFIG)"
fi
swift build "${BUILD_ARGS[@]}"
BUILT_DIRECTORY=$(swift build "${BUILD_ARGS[@]}" --show-bin-path)
BUILT_BINARY="$BUILT_DIRECTORY/Detours"
[ -x "$BUILT_BINARY" ] || { log_error "Built executable missing: $BUILT_BINARY"; exit 1; }
log_info "Bundle executable: $BUILT_BINARY"
log_ok "Build complete"

# Create app bundle
log_info "Create app bundle"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"
mkdir -p "$APP_DIR/Contents/Resources/Servers"
cp "$BUILT_BINARY" "$APP_DIR/Contents/MacOS/Detours"
SPARKLE="$APP_DIR/Contents/Frameworks/Sparkle.framework"
mkdir -p "$SPARKLE" "$APP_DIR/Contents/Resources/Sparkle"
cp .build/checkouts/Sparkle/LICENSE "$APP_DIR/Contents/Resources/Sparkle/LICENSE"
SPARKLE_SOURCE=".build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
rsync -a --exclude XPCServices "$SPARKLE_SOURCE/" "$SPARKLE/"
log_info "Build universal 7zz"
resources/scripts/build-7zz.sh "$DEPLOYMENT_TARGET.0" "$PWD/$APP_DIR/Contents/MacOS/7zz"
cp "$SERVER_DIR"/{pdftotext,pdftotext.exe,poppler-data.zip,pdf-licenses.txt} "$APP_DIR/Contents/Resources/Servers/"
cp "$LINUX_SERVER_BINARY" "$APP_DIR/Contents/Resources/Servers/"
cp "$DARWIN_SERVER_BINARY" "$APP_DIR/Contents/Resources/Servers/"
cp -R "$PREVIEW_ASSETS_DIR" "$APP_DIR/Contents/Resources/PreviewAssets"
mkdir -p "$APP_DIR/Contents/Resources/SevenZip"
cp src/SevenZip/README.md src/SevenZip/License.txt src/SevenZip/copying.txt src/SevenZip/unRarLicense.txt "$APP_DIR/Contents/Resources/SevenZip/"

# actool writes the icon and accent keys into a partial Info.plist, merged below, and it
# can exit 0 having written nothing, so check that the asset catalog really holds the icon,
# its pre-26 renditions and the accent, and that the fallback .icns was written.
log_info "Compile app icon and accent colour"
ACTOOL_PARTIAL_PLIST=".build/app/actool-partial-info.plist"
rm -f .build/app/actool-partial-info.plist
xcrun actool resources/icons/Assets.xcassets "resources/icons/$APP_ICON_NAME.icon" \
    --compile "$APP_DIR/Contents/Resources" \
    --platform macosx \
    --minimum-deployment-target "$DEPLOYMENT_TARGET.0" \
    --app-icon "$APP_ICON_NAME" \
    --accent-color "$ACCENT_COLOR_NAME" \
    --output-partial-info-plist "$ACTOOL_PARTIAL_PLIST" \
    --output-format human-readable-text --errors --warnings >&2
ASSET_CATALOG="$APP_DIR/Contents/Resources/Assets.car"
[ -s "$ASSET_CATALOG" ] || { log_error "actool wrote no $ASSET_CATALOG"; exit 1; }
[ -s "$APP_DIR/Contents/Resources/$APP_ICON_NAME.icns" ] || { log_error "actool wrote no $APP_ICON_NAME.icns"; exit 1; }
ASSET_CATALOG_INFO="$(xcrun assetutil --info "$ASSET_CATALOG")"
for ASSET in "IconImageStack:$APP_ICON_NAME" "Icon Image:$APP_ICON_NAME" "Color:$ACCENT_COLOR_NAME"; do
    if ! jq -e --arg type "${ASSET%%:*}" --arg name "${ASSET#*:}" \
        'any(.[]; .AssetType == $type and .Name == $name)' <<< "$ASSET_CATALOG_INFO" >/dev/null; then
        log_error "$ASSET_CATALOG has no ${ASSET%%:*} named ${ASSET#*:}"
        exit 1
    fi
done
log_ok "App icon and accent colour compiled"

echo -n "APPL????" > "$APP_DIR/Contents/PkgInfo"

cat > "$APP_DIR/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>Detours</string>
    <key>CFBundleExecutable</key>
    <string>Detours</string>
    <key>CFBundleIdentifier</key>
    <string>com.detours.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Detours</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>SUFeedURL</key>
    <string>https://detours-app.github.io/detours/appcast.xml</string>
    <key>SUPublicEDKey</key>
    <string>zc9byh04m5jXCSGqABJs0IMo72T3CrHkNGIDq6huwb0=</string>
    <key>SURequireSignedFeed</key>
    <true/>
    <key>SUVerifyUpdateBeforeExtraction</key>
    <true/>
    <key>SURequireFeedBundleIdentifier</key>
    <true/>
    <key>SUAllowsPackageUpdates</key>
    <false/>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>Detours needs to control Finder to open Get Info windows and close them when quitting.</string>
    <key>NSDesktopFolderUsageDescription</key>
    <string>Detours needs access to your Desktop so you can browse and manage its files.</string>
    <key>NSDocumentsFolderUsageDescription</key>
    <string>Detours needs access to your Documents folder so you can browse and manage its files.</string>
    <key>NSDownloadsFolderUsageDescription</key>
    <string>Detours needs access to your Downloads folder so you can browse and manage its files.</string>
    <key>NSFileProviderDomainUsageDescription</key>
    <string>Detours needs access to files managed by your file providers so you can browse and manage them.</string>
    <key>NSNetworkVolumesUsageDescription</key>
    <string>Detours needs access to network volumes so you can browse and manage their files.</string>
    <key>NSRemovableVolumesUsageDescription</key>
    <string>Detours needs access to removable volumes so you can browse and manage their files.</string>
</dict>
</plist>
EOF
/usr/libexec/PlistBuddy -c "Merge $ACTOOL_PARTIAL_PLIST" "$APP_DIR/Contents/Info.plist"
require_plist_value "$APP_DIR/Contents/Info.plist" CFBundleIconFile "$APP_ICON_NAME"
require_plist_value "$APP_DIR/Contents/Info.plist" CFBundleIconName "$APP_ICON_NAME"
require_plist_value "$APP_DIR/Contents/Info.plist" NSAccentColorName "$ACCENT_COLOR_NAME"
log_ok "App bundle created"

# Codesign
log_info "Codesign app bundle"
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:-Developer ID Application: Marco Fruh (AHUQTWVD7X)}"
CODESIGN_KEYCHAIN="${CODESIGN_KEYCHAIN:-}"
CODESIGN_KEYCHAIN_PASSWORD="${CODESIGN_KEYCHAIN_PASSWORD:-}"
CODESIGN_KEYCHAIN_PASSWORD_FILE="${CODESIGN_KEYCHAIN_PASSWORD_FILE:-}"
ENTITLEMENTS="resources/Detours.entitlements"

if [ -n "$CODESIGN_KEYCHAIN_PASSWORD_FILE" ]; then
    CODESIGN_KEYCHAIN_PASSWORD="$(cat "$CODESIGN_KEYCHAIN_PASSWORD_FILE")"
fi

if [ -n "$CODESIGN_KEYCHAIN" ] && [ -n "$CODESIGN_KEYCHAIN_PASSWORD" ]; then
    /usr/bin/security unlock-keychain -p "$CODESIGN_KEYCHAIN_PASSWORD" "$CODESIGN_KEYCHAIN"
    CODESIGN_KEYCHAIN_PASSWORD=""
fi

CODESIGN_BASE_ARGS=(--force --timestamp --options runtime -s "$CODESIGN_IDENTITY")
if [ -n "$CODESIGN_KEYCHAIN" ]; then
    CODESIGN_BASE_ARGS+=(--keychain "$CODESIGN_KEYCHAIN")
fi

/usr/bin/codesign "${CODESIGN_BASE_ARGS[@]}" "$APP_DIR/Contents/Resources/Servers/detours-server-x86_64-darwin" 2>&1

/usr/bin/codesign "${CODESIGN_BASE_ARGS[@]}" "$APP_DIR/Contents/MacOS/7zz"

for COMPONENT in "$SPARKLE/Versions/Current/Autoupdate" "$SPARKLE/Versions/Current/Updater.app" "$SPARKLE"; do
    /usr/bin/codesign "${CODESIGN_BASE_ARGS[@]}" "$COMPONENT"
done
CODESIGN_APP_ARGS=("${CODESIGN_BASE_ARGS[@]}" --entitlements "$ENTITLEMENTS")
/usr/bin/codesign "${CODESIGN_APP_ARGS[@]}" "$APP_DIR" 2>&1
/usr/bin/codesign --verify --deep --strict "$APP_DIR"
log_ok "Codesigned"

if [ "$UNIVERSAL" = true ] || [ "$NO_INSTALL" = true ]; then
    if [ "$UNIVERSAL" = true ]; then
        log_ok "Universal bundle ready ($(lipo -archs "$APP_DIR/Contents/MacOS/Detours"))"
        log_info "Copy .build/app/Detours.app to wraith, e.g.: scp -r .build/app/Detours.app wraith:/Applications/"
    else
        log_ok "Done (app bundle at .build/app/Detours.app)"
    fi
    exit 0
fi

# Remove stale copies
log_info "Check for stale installations"
STALE_FOUND=false
BUILD_APP_PATH="$(cd "$(dirname "$APP_DIR")" && pwd)/$(basename "$APP_DIR")"
while IFS= read -r app_path; do
    [ -d "$app_path" ] || continue
    # Use a same-file test (-ef compares device+inode) instead of string equality.
    # On case-insensitive APFS, mdfind's indexed path casing can differ from the
    # pwd-derived path, so a string compare would miss the self-exclusion and the
    # sweep would delete the freshly-built bundle before it is installed.
    [ "$app_path" -ef "$BUILD_APP_PATH" ] && continue
    [ "$app_path" -ef "/Applications/Detours.app" ] && continue
    log_info "Remove stale copy: $app_path"
    rm -rf "$app_path"
    STALE_FOUND=true
done < <(mdfind "kMDItemCFBundleIdentifier == 'com.detours.app'" 2>/dev/null)
if [ "$STALE_FOUND" = true ]; then
    log_ok "Stale copies removed"
else
    log_ok "No stale copies found"
fi

# Install
log_info "Install to /Applications"
rm -rf /Applications/Detours.app
mv .build/app/Detours.app /Applications/Detours.app
log_ok "Installed"

# Always relaunch after successful build unless a caller explicitly owns launch.
if [ "${DETOURS_BUILD_SKIP_RELAUNCH:-}" = "1" ]; then
    log_info "Skip relaunch"
else
    log_info "Relaunch Detours"
    open -g /Applications/Detours.app
    log_ok "Relaunched"
fi

log_ok "Done"
