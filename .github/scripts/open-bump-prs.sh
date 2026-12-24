#!/usr/bin/env bash
# Updates the outdated formulae and opens a PR for each: open-bump-prs.sh [--dry-run]
# CircleCI runs it every hour, with a GITHUB_TOKEN that may write contents and pull requests here.
# A PR of an earlier version of the same formula is closed. Each version is proposed only once.
set -euo pipefail

cd "$(dirname "$0")/../.."
repo=dalisoft/homebrew-tap
base=$(git rev-parse HEAD)

api() { # path, curl options...
  local path=$1 answer
  shift
  answer=$(curl --fail-with-body --silent --show-error --header "Authorization: Bearer $GITHUB_TOKEN" \
    --header "Accept: application/vnd.github+json" "$@" "https://api.github.com/$path") ||
    { echo "$path: $answer" >&2; return 1; }
  echo "$answer"
}

branch_exists() { git ls-remote --exit-code --heads origin "refs/heads/$1" >/dev/null; }

# Bash ignores `set -e` in functions that are called in a condition, so each step says what happens.
push_update() { # formula version branch
  local name=$1 version=$2 branch=$3 file=Formula/$1.rb result
  # The README with the new version of this formula only.
  git show "$base:README.md" | sed -E "s/^(\| \`$name\` \|.*\| )[^|]+( \|)$/\1$version\2/" >"$work/README.md"
  jq -n --arg ref "refs/heads/$branch" --arg sha "$base" '{ref: $ref, sha: $sha}' |
    api "repos/$repo/git/refs" --data @- >/dev/null || return 1
  # GitHub signs commits that are made this way.
  # shellcheck disable=SC2016
  result=$(jq -n --arg repo "$repo" --arg branch "$branch" --arg head "$base" \
    --arg title "chore: update $name to $version" \
    --arg file "$file" --rawfile formula "$file" --rawfile readme "$work/README.md" '{
      query: "mutation($input: CreateCommitOnBranchInput!) { createCommitOnBranch(input: $input) { commit { url } } }",
      variables: {input: {
        branch: {repositoryNameWithOwner: $repo, branchName: $branch},
        expectedHeadOid: $head,
        message: {headline: $title},
        fileChanges: {additions: [
          {path: $file, contents: ($formula | @base64)},
          {path: "README.md", contents: ($readme | @base64)}
        ]}
      }}
    }' | api graphql --data @-)
  # GraphQL reports errors with the status 200.
  if ! jq -e .data.createCommitOnBranch.commit.url <<<"$result" >/dev/null; then
    echo "$result" >&2
    # Without the commit, the next run has to start again.
    api "repos/$repo/git/refs/heads/$branch" --request DELETE
    return 1
  fi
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
