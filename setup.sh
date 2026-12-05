#!/bin/bash
# Gives the app an identifier of your own. Apple requires every app's
# identifier to be unique, so the one in this repository only works for the
# person who made it. Run this once after cloning, before opening Xcode:
#
#   ./setup.sh com.yourname.minimalhome
#
set -euo pipefail
cd "$(dirname "$0")"

new="${1:-}"
if ! [[ "$new" =~ ^[a-z0-9]+(\.[a-z0-9-]+)+$ ]]; then
  echo "Usage: ./setup.sh com.yourname.minimalhome"
  echo "Use lowercase letters, digits, dots and hyphens, with at least one dot."
  exit 1
fi

old="$(sed -n 's/^  bundleIdPrefix: //p' project.yml)"
if [ -z "$old" ]; then
  echo "Could not find the current identifier in project.yml."
  exit 1
fi
if [ "$old" = "$new" ]; then
  echo "Already set to $new."
  exit 0
fi

pattern="$(printf '%s' "$old" | sed 's/\./\\./g')"
count=0
while IFS= read -r file; do
  sed -i '' "s/$pattern/$new/g" "$file"
  count=$((count + 1))
done < <(grep -rlF "$old" --exclude-dir=.git --exclude-dir=build --exclude-dir=docs --exclude=setup.sh .)

echo "Changed $old to $new in $count files."
echo "Now open MinimalHome.xcodeproj and choose your team for both targets."
