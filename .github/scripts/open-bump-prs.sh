#!/usr/bin/env bash
# Updates the outdated formulae and opens a PR for each: open-bump-prs.sh [--dry-run]
# CircleCI runs it every hour, with a GITHUB_TOKEN that may write contents and pull requests here.
# A PR of an earlier version of the same formula is closed. A version is proposed only once, as long as
# its branch exists.
set -euo pipefail

cd "$(dirname "$0")/../.."
repo=dalisoft/homebrew-tap
base=$(git rev-parse HEAD)

api() { # path, curl options...
  local path=$1
  shift
  curl --fail-with-body --silent --show-error --header "Authorization: Bearer $GITHUB_TOKEN" \
    --header "Accept: application/vnd.github+json" "$@" "https://api.github.com/$path"
}

propose() { # formula version branch
  local name=$1 version=$2 branch=$3 file=Formula/$1.rb title="chore: update $1 to $2" result number url
  # The README with the new version of this formula only.
  git show "$base:README.md" | sed -E "s/^(\| \`$name\` \|.*\| )[^|]+( \|)$/\1$version\2/" >"$work/README.md"
  jq -n --arg ref "refs/heads/$branch" --arg sha "$base" '{ref: $ref, sha: $sha}' |
    api "repos/$repo/git/refs" --data @- >/dev/null
  # GitHub signs commits that are made this way.
  # shellcheck disable=SC2016
  result=$(jq -n --arg repo "$repo" --arg branch "$branch" --arg head "$base" --arg title "$title" \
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
  jq -e .data.createCommitOnBranch.commit.url <<<"$result" >/dev/null || { echo "$result" >&2; return 1; }
  url=$(jq -n --arg title "$title" --arg head "$branch" --arg base master \
    --arg body "Opened by \`.github/scripts/open-bump-prs.sh\` on CircleCI, after \`brew style\` and \`brew audit\`." \
    '{title: $title, head: $head, base: $base, body: $body}' | api "repos/$repo/pulls" --data @- | jq -r .html_url)
  echo "$url"
  api "repos/$repo/pulls?state=open&per_page=100" |
    jq -r --arg prefix "bump-$name-" --arg branch "$branch" --arg repo "$repo" \
      '.[] | select(.head.repo.full_name == $repo and (.head.ref | startswith($prefix)) and .head.ref != $branch) | .number' |
    while read -r number; do
      api "repos/$repo/pulls/$number" --request PATCH --data '{"state": "closed"}' >/dev/null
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
  if git ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null; then
    echo "$branch was proposed before"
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
    propose "$name" "$version" "$branch" || failed=1
  fi
done <"$work/bumps"
exit $failed
