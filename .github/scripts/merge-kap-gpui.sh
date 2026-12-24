#!/usr/bin/env bash
# Moves master to the commit that update-kap-gpui.sh made and that has been checked: merge-kap-gpui.sh <branch>
set -euo pipefail

cd "$(dirname "$0")/../.."
# shellcheck source=.github/scripts/github.sh
. .github/scripts/github.sh

# Fails if master has changed since. Then the next hourly run starts again.
merged=yes
jq -n --arg sha "$base" '{sha: $sha, force: false}' |
  api "repos/$repo/git/refs/heads/master" --request PATCH --data @- >/dev/null || merged=
delete_branch "$1"
[ -n "$merged" ]
echo "master is at $base"
