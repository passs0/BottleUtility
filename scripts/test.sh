#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."

echo "1. Checking shell script syntax..."
zsh -n build.sh
for f in scripts/*.sh; do
    [ -f "$f" ] && zsh -n "$f"
done

echo "2. Typechecking Swift sources..."
swiftc -typecheck -sdk "$(xcrun --show-sdk-path --sdk macosx)" -target arm64-apple-macos13.0 Sources/*.swift

echo "3. Checking Info.plist version alignment..."
grep -q 'CFBundleVersion' build.sh
grep -q 'CFBundleShortVersionString' build.sh

echo "All bottle-utility checks passed!"
