class CuaDriver < Formula
  desc "Open-source computer-use driver (CLI)"
  homepage "https://cua.ai"
  version "0.88.2"
  license "MIT"

  livecheck do
    # :stable resolves to the first per-arch tarball; the repo is derived from it.
    # :git (ls-remote --tags) is required: trycua/cua is a monorepo, so
    # :github_latest only sees the newest product tag, :github_releases only
    # scans the first 30 releases, and upstream flags releases as prereleases
    # (git tags carry no such flag; the regex still excludes nightly-* tags).
    url :stable
    regex(/^cua-driver-rs-v?(\d+(?:\.\d+)+)$/i)
    strategy :git
  end

  on_macos do
    on_arm do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.88.2/cua-driver-rs-0.88.2-darwin-arm64.tar.gz"
      sha256 "796dc8957a91129f4289184423c056563ed8c0295bb88c8d595c89740f8fe0bb"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.88.2/cua-driver-rs-0.88.2-darwin-x86_64.tar.gz"
      sha256 "431fe36ac5d18423dddbe5f684c80bd1ded19866aab63157f12ea1bbc717adb3"
    end
    # Upstream docs: macOS 14+ required.
    depends_on macos: :sonoma
  end

  on_linux do
    on_arm do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.88.2/cua-driver-rs-0.88.2-linux-arm64.tar.gz"
      sha256 "eccafb67bdccadfb9506966b0b94679889cea676034763939ea36f5502007919"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.88.2/cua-driver-rs-0.88.2-linux-x86_64.tar.gz"
      sha256 "65c25f95ed963d795bad3e9c3344680870f44b322a8c01adeb56d16ebe91636b"
    end
    # Prebuilt Rust binary; gcc provides runtime linker on Linux.
    depends_on "gcc"
  end

  def install
    # Tarball layout (verified read-only, never executed):
    #   cua-driver-rs-<version>-<target>/cua-driver
    #   cua-driver-rs-<version>-<target>/cua-cursor-theme
    #   [+ CuaDriver.app on macOS, wayland-helper on Linux — intentionally not installed]
    # Install CLI binaries only to keep formula side-effect free (no /Applications writes,
    # no LaunchAgents, no PATH rc edits performed by upstream install.sh).
    bin.install Dir["cua-driver-rs-*/cua-driver"].first => "cua-driver"
    bin.install Dir["cua-driver-rs-*/cua-cursor-theme"].first => "cua-cursor-theme"
  end

  def caveats
    <<~EOS
      This formula installs the CLI binaries only (`cua-driver`, `cua-cursor-theme`).
      Upstream install.sh also installs /Applications/CuaDriver.app (macOS TCC),
      LaunchAgents/Scheduled Tasks and PATH edits — none of that is done here.
      Linux requires X11/XWayland plus system libs (e.g. `libxi6`, `at-spi2-core`);
      Wayland support is opt-in via CUA_DRIVER_RS_ENABLE_WAYLAND=1.
      See: https://cua.ai/docs/how-to-guides/driver/install

      Full uninstall (formulae have no `zap` stanza — that is cask-only):
        brew uninstall --force cua-driver
        # Only if you previously used upstream install.sh (this formula never creates these):
        # rm -rf ~/.cua-driver
        # rm -rf /Applications/CuaDriver.app
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/cua-driver --version")
  end
end
