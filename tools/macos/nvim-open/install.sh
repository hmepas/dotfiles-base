#!/usr/bin/env bash
# Build and install /Applications/NvimOpen.app (opens files in Ghostty + nvim).
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
  echo "This script requires macOS." >&2
  exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app="/Applications/NvimOpen.app"

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$script_dir/Info.plist" "$app/Contents/Info.plist"
cp "$script_dir/main.swift" "$app/Contents/Resources/main.swift"

swiftc -O -sdk "$(xcrun --show-sdk-path)" \
  "$script_dir/main.swift" \
  -o "$app/Contents/MacOS/NvimOpen"

codesign --force --deep --sign - "$app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"

# to open .md files in nvim inside Ghossty run this
if command -v duti >/dev/null 2>&1; then
  duti -s local.nvimopen .md all
fi

# Or use Zed as an GUI alternative
# duti -s dev.zed.Zed .md all
