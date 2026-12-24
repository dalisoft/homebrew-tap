#!/usr/bin/env bash
# Updates the outdated formulae and opens a PR for each: open-bump-prs.sh [--dry-run]
# CircleCI runs it every hour, with a GITHUB_TOKEN that may write contents and pull requests here.
# A PR of an earlier version of the same formula is closed. Each version is proposed only once.
set -euo pipefail

cd "$(dirname "$0")/../.."
# shellcheck source=.github/scripts/github.sh
. .github/scripts/github.sh

push_update() { # formula version branch
  # The README with the new version of this formula only.
  git show "$base:README.md" | sed -E "s/^(\| \`$1\` \|.*\| )[^|]+( \|)$/\1$2\2/" >"$work/README.md"
  push_commit "$3" "chore: update $1 to $2" "Formula/$1.rb" "Formula/$1.rb" README.md "$work/README.md"
}

open_pr() { # formula version branch
  local name=$1 version=$2 branch=$3 number older
  jq -n --arg title "chore: update $name to $version" --arg head "$branch" \
    --arg body "Opened by \`.github/scripts/open-bump-prs.sh\` on CircleCI, after \`brew style\` and \`brew audit\`." \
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
python3 .github/scripts/autobump.py | tee "$work/bumps" || failed=1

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
  if ! command -v brew >/dev/null; then
    git clone --quiet --depth 1 https://github.com/Homebrew/brew "$work/brew"
    export PATH=$work/brew/bin:$PATH HOMEBREW_NO_AUTO_UPDATE=1
  fi
  tap=$(brew --repository)/Library/Taps/dalisoft/homebrew-tap
  if [ ! -d "$tap" ]; then
    mkdir -p "$tap"
    cp -R . "$tap/"
    if brew trust --help >/dev/null 2>&1; then brew trust --tap dalisoft/tap; fi
  fi
  if ! { brew style "dalisoft/tap/$name" && brew audit --strict --online "dalisoft/tap/$name"; }; then
    echo "The checks of $name $version failed" >&2
    failed=1
  elif [ "${1:-}" = --dry-run ]; then
    echo "Would propose $name $version"
  else
    { push_update "$name" "$version" "$branch" && open_pr "$name" "$version" "$branch"; } || failed=1
  fi
done <"$work/bumps"
exit $failed
