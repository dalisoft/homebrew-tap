#!/usr/bin/env bash
# Looks for a new release of https://github.com/dalisoft/kap-gpui and puts the cask with its version and
# checksums on a branch. CircleCI runs it every hour. The branch starts a job on a Mac, which installs
# the app and then runs merge-kap-gpui.sh.
set -euo pipefail

cd "$(dirname "$0")/../.."
# shellcheck source=.github/scripts/github.sh
. .github/scripts/github.sh
cask=Casks/kap-gpui.rb
app_repo=dalisoft/kap-gpui

current=$(sed -n 's/^  version "\(.*\)"$/\1/p' "$cask")
# Pre-releases count. Tags that aren't a plain version don't.
latest=$(api "repos/$app_repo/releases?per_page=100" |
  jq -r '.[] | select(.draft | not) | .tag_name | select(test("^v[0-9]+([.][0-9]+)+$")) | ltrimstr("v")' |
  sort -V | tail -n 1)
[ -n "$latest" ] || { echo "$app_repo has no release" >&2; exit 1; }
if [ "$(printf '%s\n' "$current" "$latest" | sort -V | tail -n 1)" = "$current" ]; then
  echo "Kap GPUI $current is the newest version"
  exit
fi
branch=bump-kap-gpui-$latest
if branch_exists "$branch"; then
  echo "$branch is waiting for its check on a Mac"
  exit
fi

sums=$(curl -fsSL "https://github.com/$app_repo/releases/download/v$latest/SHA256SUMS")
sum_of() {
  local sum
  sum=$(awk -v file="Kap-$latest-macos-$1.dmg" '$2 == file { print $1 }' <<<"$sums")
  [[ $sum =~ ^[0-9a-f]{64}$ ]] || { echo "v$latest has no checksum for $1" >&2; exit 1; }
  echo "$sum"
}
arm=$(sum_of aarch64)
intel=$(sum_of x86_64)
sed -i.bak -E \
  -e "s/^(  version )\".*\"/\1\"$latest\"/" \
  -e "s/^(  sha256 arm:   )\".*\"/\1\"$arm\"/" \
  -e "s/^(         intel: )\".*\"/\1\"$intel\"/" "$cask"
rm "$cask.bak"
for value in "$latest" "$arm" "$intel"; do
  grep -qF "\"$value\"" "$cask" || { echo "Updating $cask failed" >&2; exit 1; }
done
echo "$current -> $latest"

push_commit "$branch" "chore: update kap-gpui to $latest" "$cask" "$cask"
