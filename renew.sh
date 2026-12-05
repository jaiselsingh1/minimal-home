#!/bin/bash
# Rebuilds Minimal Home and reinstalls it on your iPhone, so the 7-day
# signing of a free Apple ID doesn't lapse. Your settings are kept.
#
# Needs a file named .renew.env next to this script with two lines:
#   TEAM_ID=XXXXXXXXXX      (Xcode > Settings > Accounts > your team's ID)
#   DEVICE_ID=0000...       (xcrun devicectl list devices)
set -euo pipefail
cd "$(dirname "$0")"

[ -f .renew.env ] && source .renew.env
: "${TEAM_ID:?Set TEAM_ID in .renew.env}"
: "${DEVICE_ID:?Set DEVICE_ID in .renew.env}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

app=build/Build/Products/Release-iphoneos/MinimalHome.app
echo "== $(date '+%Y-%m-%d %H:%M') renewing =="

xcodebuild -project MinimalHome.xcodeproj -scheme MinimalHome \
  -configuration Release -destination generic/platform=iOS \
  -derivedDataPath build -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic build > build.log 2>&1 \
  || { echo "Build failed:"; grep -E "error:" build.log | head -5; exit 1; }

expires=$(security cms -D -i "$app/embedded.mobileprovision" 2>/dev/null \
  | plutil -extract ExpirationDate raw - 2>/dev/null || echo unknown)

xcrun devicectl device install app --device "$DEVICE_ID" "$app" > install.log 2>&1 \
  || { echo "Built, but could not reach the iPhone. Is it unlocked and nearby?"; tail -3 install.log; exit 1; }

echo "Installed. Signing is valid until $expires."
