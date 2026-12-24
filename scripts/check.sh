#!/usr/bin/env bash
# Checks all formulae and casks like Homebrew does. It installs nothing of them. It is for CI, where brew
# doesn't know the tap yet.
set -euo pipefail

cd "$(dirname "$0")/.."
# shellcheck source=scripts/homebrew.sh
. scripts/homebrew.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
install_homebrew "$work"

formulae=() casks=()
for file in Formula/*.rb; do formulae+=("dalisoft/tap/$(basename "$file" .rb)"); done
for file in Casks/*.rb; do casks+=("dalisoft/tap/$(basename "$file" .rb)"); done
brew style "${formulae[@]}" "${casks[@]}"
brew audit --formula --strict --online --new "${formulae[@]}"
# Without --online, because looking into a .dmg needs a Mac. check-kap-gpui.sh does that.
brew audit --cask --except=signing "${casks[@]}"
# Only informs: a new version is no reason to fail.
brew livecheck "${formulae[@]}" "${casks[@]}" || true
