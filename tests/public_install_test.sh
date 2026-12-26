#!/usr/bin/env bash
# Fetch and exercise the exact public README input, not the working-tree script.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/base-demo-public-install.XXXXXX")"
trap 'rm -rf "$fixture"' EXIT

# Fail closed if the documented quick-start shape changes without test review.
read -r url digest < <(python3 - "$root/README.md" <<'PY'
import re
import sys
from pathlib import Path

section = Path(sys.argv[1]).read_text().split('## Quick Start\n', 1)[1]
block = section.split('```bash\n', 1)[1].split('```', 1)[0]
urls = re.findall(
    r'curl -fsSL (https://github\.com/basefoundry/base-demo/releases/download/v[0-9]+\.[0-9]+\.[0-9]+/install\.sh) -o install\.sh',
    block,
)
digests = re.findall(r"printf '%s  install.sh\\n' ([0-9a-f]{64}) \| shasum -a 256 -c -", block)
if len(urls) != 1 or len(digests) != 1:
    sys.exit('public bootstrap must have one exact-commit URL and SHA-256 gate')
if 'RUN_UPDATE_PROFILE=false bash install.sh' not in block:
    sys.exit('public bootstrap must explicitly opt out of profile updates')
print(urls[0], digests[0])
PY
)
curl --fail --silent --show-error --location "$url" -o "$fixture/install.sh"
printf '%s  %s\n' "$digest" "$fixture/install.sh" | shasum -a 256 -c -
chmod +x "$fixture/install.sh"
# The pinned historical asset predates #323. Keep its existing smoke coverage
# without pretending that it contains the new source-only library bootstrap.
legacy_bash_bootstrap=0
if [[ "$url" == https://github.com/basefoundry/base-demo/releases/download/v0.2.1/install.sh ]]; then
  legacy_bash_bootstrap=1
  printf 'Historical v0.2.1 installer retains #323; new library-bootstrap cases remain source/future-release gates.\n'
fi
BASE_DEMO_TEST_BOOTSTRAP="$fixture/install.sh" \
  BASE_DEMO_TEST_LEGACY_BASH_BOOTSTRAP="$legacy_bash_bootstrap" \
  bats "$root/tests/install_test.bats"
