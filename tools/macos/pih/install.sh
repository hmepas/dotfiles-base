#!/usr/bin/env bash
# Build and install pih (save clipboard image on Ctrl-V) into ~/bin/pih.
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
  echo "This script requires macOS." >&2
  exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
prefix="${PREFIX:-$HOME}"
bin_dir="$prefix/bin"

if [[ -L "$bin_dir" ]]; then
  echo "Refusing to write through directory symlink: $bin_dir" >&2
  exit 1
fi

tmp="$(mktemp -t pih.XXXXXX)"
trap 'rm -f "$tmp"' EXIT

swiftc -O -sdk "$(xcrun --show-sdk-path)" "$script_dir/pih.swift" -o "$tmp"
install -d "$bin_dir"
install -m 755 "$tmp" "$bin_dir/pih"
