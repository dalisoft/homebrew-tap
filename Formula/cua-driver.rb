class CuaDriver < Formula
  desc "Open-source computer-use driver (CLI)"
  homepage "https://cua.ai"
  version "0.92.2"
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
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.2/cua-driver-rs-0.92.2-darwin-arm64.tar.gz"
      sha256 "db22ecf7a8be8673a0f424551b4dd25c359d5db4bfb9338bad8f52c29db25308"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.2/cua-driver-rs-0.92.2-darwin-x86_64.tar.gz"
      sha256 "72f39dbf67b9c21cdd482ea5da10f847dcc2fbc68342cdddc3ba3cb105b0527a"
    end
    # Upstream docs: macOS 14+ required.
    depends_on macos: :sonoma
  end

  on_linux do
    on_arm do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.2/cua-driver-rs-0.92.2-linux-arm64.tar.gz"
      sha256 "ae355fa611a4df8fea39346076c148522e65e2af01a58422333895394d142e94"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.2/cua-driver-rs-0.92.2-linux-x86_64.tar.gz"
      sha256 "2a9a0ec7bc18cf1b799edd6ea4f7d1a29b3c76d316f1aa787d4aa51d4b1d07fb"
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
