class CuaDriver < Formula
  desc "Open-source computer-use driver (CLI)"
  homepage "https://cua.ai"
  version "0.89.0"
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
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.89.0/cua-driver-rs-0.89.0-darwin-arm64.tar.gz"
      sha256 "1af5851ef16360ff4e64662ea2fb920523655af5b3a0388d0cf2e1be08f4ed22"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.89.0/cua-driver-rs-0.89.0-darwin-x86_64.tar.gz"
      sha256 "31aabd414f781cbf4466a6ddf6f65ad8909b0748634a78842621df357db59a89"
    end
    # Upstream docs: macOS 14+ required.
    depends_on macos: :sonoma
  end

  on_linux do
    on_arm do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.89.0/cua-driver-rs-0.89.0-linux-arm64.tar.gz"
      sha256 "91fb1db0fd0197807cd2cb3d059fb7dfd1fdcb013ef19bcef6607bf70ab823cd"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.89.0/cua-driver-rs-0.89.0-linux-x86_64.tar.gz"
      sha256 "8aa074ceb3a2f82836699997e201aa67d36c044883bf753bad2fdc660b9eab43"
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
