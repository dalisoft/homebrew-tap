# shellcheck shell=bash
# Functions for the scripts that change this repository. They need GITHUB_TOKEN, curl and jq.
# Bash ignores `set -e` in functions that are called in a condition, so each returns its failure.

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

create_branch() { # name commit
  jq -n --arg ref "refs/heads/$1" --arg sha "$2" '{ref: $ref, sha: $sha}' |
    api "repos/$repo/git/refs" --data @- >/dev/null
}

delete_branch() { api "repos/$repo/git/refs/heads/$1" --request DELETE >/dev/null; }

# Makes a branch of the checked out commit with one commit, which GitHub signs. The commit is made on
# another branch, which CircleCI ignores: it would run the jobs of a branch without its commit too.
push_commit() { # branch title, then for each file its path and the file with its new content
  local branch=$1 title=$2 files='[]' result commit work=prepare-$1
  shift 2
  while [ $# -gt 0 ]; do
    files=$(jq --arg path "$1" --rawfile content "$2" '. + [{path: $path, contents: ($content | @base64)}]' <<<"$files") || return 1
    shift 2
  done
  if branch_exists "$work"; then delete_branch "$work" || return 1; fi
  create_branch "$work" "$base" || return 1
  # shellcheck disable=SC2016
  result=$(jq -n --arg repo "$repo" --arg branch "$work" --arg head "$base" --arg title "$title" \
    --argjson files "$files" '{
      query: "mutation($input: CreateCommitOnBranchInput!) { createCommitOnBranch(input: $input) { commit { oid url } } }",
      variables: {input: {
        branch: {repositoryNameWithOwner: $repo, branchName: $branch},
        expectedHeadOid: $head,
        message: {headline: $title},
        fileChanges: {additions: $files}
      }}
    }' | api graphql --data @-)
  # GraphQL reports errors with the status 200.
  if ! jq -er .data.createCommitOnBranch.commit.url <<<"$result"; then
    echo "$result" >&2
    delete_branch "$work"
    return 1
  fi
  commit=$(jq -r .data.createCommitOnBranch.commit.oid <<<"$result")
  create_branch "$branch" "$commit" || return 1
  delete_branch "$work"
}
