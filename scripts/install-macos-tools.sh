#!/usr/bin/env bash
# Build and install local macOS Swift tools (NvimOpen.app, pih).
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
  echo "This script requires macOS." >&2
  exit 1
fi

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

"$repo_dir/tools/macos/nvim-open/install.sh"
"$repo_dir/tools/macos/pih/install.sh"
