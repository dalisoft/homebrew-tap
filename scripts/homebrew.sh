# shellcheck shell=bash
# Makes brew know this tap with the files as they are here, and installs brew into a folder if needed.
install_homebrew() { # folder
  local tap
  if ! command -v brew >/dev/null; then
    git clone --quiet --depth 1 https://github.com/Homebrew/brew "$1/brew"
    export PATH=$1/brew/bin:$PATH HOMEBREW_NO_AUTO_UPDATE=1
  fi
  tap=$(brew --repository)/Library/Taps/dalisoft/homebrew-tap
  if [ ! -d "$tap" ]; then
    mkdir -p "$tap"
    cp -R . "$tap/"
    # Older versions of brew trust every tap.
    if brew trust --help >/dev/null 2>&1; then brew trust --tap dalisoft/tap; fi
  fi
}
