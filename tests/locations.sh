#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cli=${IAC_CLI:-terraform}
command -v "$cli" >/dev/null

# Test production placement and primary IPs with fixed location metadata.
cp "$root/variables.tf" "$root/server.tf" "$root/network.tf" "$work/"
cp "$root/supported_versions.tf" "$root/supported_versions.json" "$work/"
cp "$root/tests/locations/"* "$work/"
mv "$work/main.tf.tmpl" "$work/main.tf"
"$cli" -chdir="$work" fmt -check
"$cli" -chdir="$work" init -backend=false -input=false -no-color
"$cli" -chdir="$work" test -no-color "$@"
