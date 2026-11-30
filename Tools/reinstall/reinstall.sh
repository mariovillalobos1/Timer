#!/bin/bash
#
# Rebuild Workout Timer with a fresh 7-day free-account signature and install it
# on your paired Apple TV. Run it by hand, or let schedule.sh run it twice a week.
#
#   Tools/reinstall/reinstall.sh
#
# Optional: set WORKOUT_TIMER_TV to your Apple TV's name if you have more than one.
#
# It builds whatever branch is checked out (normally main). Log:
#   ~/Library/Logs/WorkoutTimer/reinstall.log

set -euo pipefail
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
PROJECT="$REPO/WorkoutTimer.xcodeproj"
SCHEME="WorkoutTimer"
BUILD_DIR="$HOME/Library/Caches/WorkoutTimer/DerivedData"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

notify() {
    # Mac notification so you know whether it worked without opening the log.
    osascript -e "display notification \"$2\" with title \"Workout Timer\" subtitle \"$1\"" >/dev/null 2>&1 || true
}

fail() {
    log "FAILED: $*"
    notify "Reinstall failed" "$* (see ~/Library/Logs/WorkoutTimer/reinstall.log)"
    exit 1
}

log "Starting reinstall from $REPO ($(git -C "$REPO" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?'))"

# Use the full Xcode app even if the command-line tools point at the smaller
# Command Line Tools package, which doesn't include devicectl.
if [ -z "${DEVELOPER_DIR:-}" ] && ! xcode-select -p 2>/dev/null | grep -q "Xcode"; then
    for xcode in /Applications/Xcode.app /Applications/Xcode-beta.app; do
        if [ -d "$xcode/Contents/Developer" ]; then
            export DEVELOPER_DIR="$xcode/Contents/Developer"
            break
        fi
    done
fi
log "Using developer tools at ${DEVELOPER_DIR:-$(xcode-select -p 2>/dev/null)}"

# 1. Find the paired Apple TV.
if ! xcrun devicectl list devices --json-output "$TMP/devices.json" >"$TMP/devicectl.log" 2>&1; then
    cat "$TMP/devicectl.log"
    fail "Couldn't list devices (see the error above in the log)"
fi

TV_INFO="$(/usr/bin/python3 "$(dirname "$0")/find_tv.py" "$TMP/devices.json" "${WORKOUT_TIMER_TV:-}")"
TV_ID="$(sed -n 1p <<<"$TV_INFO")"
TV_NAME="$(sed -n 2p <<<"$TV_INFO")"
[ -n "$TV_ID" ] || fail "No paired Apple TV found"
log "Apple TV: $TV_NAME ($TV_ID), $(sed -n 3p <<<"$TV_INFO")"

# 2. Remove this app's old provisioning profiles (app and extension) so Xcode
#    issues brand-new 7-day ones, instead of reusing one that's about to expire.
BUNDLE_ID="$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -showBuildSettings 2>/dev/null \
    | awk -F' = ' '/ PRODUCT_BUNDLE_IDENTIFIER = / { print $2; exit }')"
[ -n "$BUNDLE_ID" ] || fail "Couldn't read the bundle identifier"

for dir in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles" \
           "$HOME/Library/MobileDevice/Provisioning Profiles"; do
    [ -d "$dir" ] || continue
    for profile in "$dir"/*.mobileprovision "$dir"/*.provisionprofile; do
        [ -f "$profile" ] || continue
        app_id="$(security cms -D -i "$profile" 2>/dev/null \
            | plutil -extract Entitlements.application-identifier raw -o - - 2>/dev/null || true)"
        # The app's profile, and its Top Shelf extension's (bundle ID + ".TopShelf").
        if [[ "$app_id" == *".$BUNDLE_ID" || "$app_id" == *".$BUNDLE_ID."* ]]; then
            log "Removing old profile $(basename "$profile")"
            rm -f "$profile"
        fi
    done
done

# 3. Build and sign for a real Apple TV (not the simulator). This also creates
#    the new provisioning profile.
#    Right after old profiles are removed, Xcode can briefly point at a profile
#    file that has already been replaced (especially while the Xcode app is open),
#    so a failed build is retried once.
build_ok=false
for attempt in 1 2; do
    log "Building $BUNDLE_ID (attempt $attempt)"
    if xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug \
        -sdk appletvos -destination "generic/platform=tvOS" -derivedDataPath "$BUILD_DIR" \
        -allowProvisioningUpdates build >"$TMP/build.log" 2>&1; then
        build_ok=true
        break
    fi
    grep -E "error:" "$TMP/build.log" | head -5 || true
    sleep 10
done
[ "$build_ok" = true ] || { tail -40 "$TMP/build.log"; fail "Build failed"; }

APP="$BUILD_DIR/Build/Products/Debug-appletvos/WorkoutTimer.app"
if [ ! -d "$APP" ]; then
    log "Build products:"; find "$BUILD_DIR/Build/Products" -maxdepth 2 2>/dev/null || true
    tail -20 "$TMP/build.log"
    fail "Build finished but the app wasn't found"
fi
log "Built $APP"

# 4. Install. The Apple TV may need a moment to wake, so retry a few times.
for attempt in 1 2 3; do
    # Asking for device details makes the Mac connect to (and wake) the Apple TV.
    xcrun devicectl device info details --device "$TV_ID" >/dev/null 2>&1 || true
    log "Installing (attempt $attempt)"
    if xcrun devicectl device install app --device "$TV_ID" "$APP" >"$TMP/install.log" 2>&1; then
        log "Installed. Good for another 7 days."
        notify "Reinstalled on Apple TV" "Good for another 7 days."
        exit 0
    fi
    cat "$TMP/install.log"
    sleep 30
done
fail "Couldn't install on the Apple TV (is it on and on the same network?)"
