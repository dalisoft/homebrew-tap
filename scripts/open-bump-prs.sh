#!/usr/bin/env bash
# Updates the outdated formulae and opens a PR for each: open-bump-prs.sh [--dry-run]
# CircleCI runs it every hour, with a GITHUB_TOKEN that may write contents and pull requests here.
# A PR of an earlier version of the same formula is closed. Each version is proposed only once.
set -euo pipefail

cd "$(dirname "$0")/.."
# shellcheck source=scripts/github.sh
. scripts/github.sh
# shellcheck source=scripts/homebrew.sh
. scripts/homebrew.sh

open_pr() { # formula version branch
  local name=$1 version=$2 branch=$3 number older
  jq -n --arg title "chore: update $name to $version" --arg head "$branch" \
    --arg body "Opened by \`scripts/open-bump-prs.sh\` on CircleCI, after \`brew style\` and \`brew audit\`." \
    '{title: $title, head: $head, base: "master", body: $body}' |
    api "repos/$repo/pulls" --data @- | jq -er .html_url || return 1
  older=$(api "repos/$repo/pulls?state=open&per_page=100" |
    jq -r --arg prefix "bump-$name-" --arg branch "$branch" --arg repo "$repo" \
      '.[] | select(.head.repo.full_name == $repo and (.head.ref | startswith($prefix)) and .head.ref != $branch) | .number') || return 1
  for number in $older; do
    api "repos/$repo/pulls/$number" --request PATCH --data '{"state": "closed"}' >/dev/null || return 1
    echo "Closed #$number, an earlier version"
  done
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0
# One that can't be checked doesn't stop the others.
python3 scripts/autobump.py | tee "$work/bumps" || failed=1

while read -r name _ arrow version _; do
  [ "$arrow" = "->" ] || continue
  branch=bump-$name-$version
  # Closed ones count too: that version isn't wanted.
  pulls=$(api "repos/$repo/pulls?state=all&head=${repo%/*}:$branch" | jq length) || { failed=1; continue; }
  if [ "$pulls" != 0 ]; then
    echo "$name $version was proposed before"
    continue
  fi
  # An earlier run made the branch after the checks, but couldn't open the PR.
  if branch_exists "$branch"; then
    if [ "${1:-}" != --dry-run ]; then open_pr "$name" "$version" "$branch" || failed=1; fi
    continue
  fi
  # Only when there is something to check.
  install_homebrew "$work"
  if ! { brew style "dalisoft/tap/$name" && brew audit --strict --online "dalisoft/tap/$name"; }; then
    echo "The checks of $name $version failed" >&2
    failed=1
  elif [ "${1:-}" = --dry-run ]; then
    echo "Would propose $name $version"
  else
    { push_commit "$branch" "chore: update $name to $version" "Formula/$name.rb" "Formula/$name.rb" && open_pr "$name" "$version" "$branch"; } || failed=1
  fi
done <"$work/bumps"
exit $failed
