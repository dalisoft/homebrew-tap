#!/usr/bin/env bash
# Brings the cask of Kap GPUI to its newest release: takes the checksums that are attached to the
# release, installs the app as a test and commits: update-kap-gpui.sh [branch]
# CircleCI runs it on a Mac after each release of https://github.com/dalisoft/kap-gpui, with a
# GITHUB_TOKEN that may write to this repository. Changes nothing when the cask is up to date.
set -euo pipefail

branch=${1:-master}
cd "$(dirname "$0")/../.."
cask=Casks/kap-gpui.rb
repo=dalisoft/kap-gpui

current=$(sed -n 's/^  version "\(.*\)"$/\1/p' "$cask")
# Pre-releases count. Tags that aren't a plain version don't.
latest=$(gh api "repos/$repo/releases?per_page=100" \
  --jq '.[] | select(.draft | not) | .tag_name | select(test("^v[0-9]+([.][0-9]+)+$")) | ltrimstr("v")' |
  sort -V | tail -n 1)
[ -n "$latest" ] || { echo "$repo has no release" >&2; exit 1; }
if [ "$(printf '%s\n' "$current" "$latest" | sort -V | tail -n 1)" = "$current" ]; then
  echo "$current is the newest version"
  exit
fi

sums=$(gh release download "v$latest" --repo "$repo" --pattern SHA256SUMS --output -)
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

.github/scripts/check-kap-gpui.sh

# GitHub signs commits that are made this way. It fails if the branch has changed since.
# shellcheck disable=SC2016
query='mutation($input: CreateCommitOnBranchInput!) {
  createCommitOnBranch(input: $input) { commit { url signature { isValid } } }
}'
jq -n --arg query "$query" --arg branch "$branch" --arg head "$(git rev-parse HEAD)" \
  --arg message "chore: update kap-gpui to $latest" --arg path "$cask" --rawfile file "$cask" \
  '{query: $query, variables: {input: {
    branch: {repositoryNameWithOwner: "dalisoft/homebrew-tap", branchName: $branch},
    expectedHeadOid: $head,
    message: {headline: $message},
    fileChanges: {additions: [{path: $path, contents: ($file | @base64)}]}
  }}}' |
  gh api graphql --input - --jq .data.createCommitOnBranch.commit
