class CuaDriver < Formula
  desc "Open-source computer-use driver (CLI)"
  homepage "https://cua.ai"
  version "0.92.1"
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
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.1/cua-driver-rs-0.92.1-darwin-arm64.tar.gz"
      sha256 "457de6ae15440b44d71d004b56d17ec5ffcaf56d003cd0a7b64a171e3d10327e"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.1/cua-driver-rs-0.92.1-darwin-x86_64.tar.gz"
      sha256 "70b841dfebe840a6b40a6f392f81cc43178423c46df188a560b0f5b79b9ca671"
    end
    # Upstream docs: macOS 14+ required.
    depends_on macos: :sonoma
  end

  on_linux do
    on_arm do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.1/cua-driver-rs-0.92.1-linux-arm64.tar.gz"
      sha256 "d5a8dd316cab14bb19200a2b8a4c871106552e1665f3c21711f617111b5a4d09"
    end
    on_intel do
      url "https://github.com/trycua/cua/releases/download/cua-driver-rs-v0.92.1/cua-driver-rs-0.92.1-linux-x86_64.tar.gz"
      sha256 "4f4bbd1a074183c01a293f45f98cc48e253539a32c853d1c4ef84ec4782c1d04"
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
