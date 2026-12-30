#!/usr/bin/env bash
# Checks the cask of Kap GPUI, installs it and removes it again. For CI: it changes the installed apps.
set -euo pipefail

cask=dalisoft/tap/kap-gpui
app=/Applications/Kap.app

tap=$(brew --repository)/Library/Taps/dalisoft/homebrew-tap
mkdir -p "$tap/Casks"
[ -d "$tap/.git" ] || git -C "$tap" init -q
cp Casks/kap-gpui.rb "$tap/Casks/"
cp -R audit_exceptions "$tap/"
if brew trust --help >/dev/null 2>&1; then brew trust --cask "$cask"; fi

brew style "$cask"
# The app isn't notarized, which the check of the signature would report.
brew audit --cask --online --except=signing "$cask"
brew install --cask "$cask"

version=$(brew list --cask --versions kap-gpui | cut -d' ' -f2)
[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" = "$version" ]
codesign --verify --deep --strict "$app"
# Otherwise macOS refuses to open it.
if xattr -r "$app" | grep -F com.apple.quarantine; then exit 1; fi
"$app/Contents/MacOS/ffmpeg" -hide_banner -version | head -n 1
brew uninstall --cask "$cask"
[ ! -e "$app" ]
echo "Version $version works"
