cask "kap-gpui" do
  arch arm: "aarch64", intel: "x86_64"

  version "4.3.0"
  sha256 arm:   "5158c54c61c234687ef9f8ea52c03705a982e4c91d74d000f6a863ad9bd8b8c5",
         intel: "5aa33f9753a88c20a043fb881e78e1d2aedfefd77551236ba542ed4229471ebf"

  url "https://github.com/dalisoft/kap-gpui/releases/download/v#{version}/Kap-#{version}-macos-#{arch}.dmg"
  name "Kap GPUI"
  desc "Screen recorder, the Rust and GPUI rewrite of Kap"
  homepage "https://github.com/dalisoft/kap-gpui"

  # The releases are marked as pre-releases, which :github_latest skips.
  livecheck do
    url :url
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_releases do |json, regex|
      json.filter_map do |release|
        next if release["draft"]

        release["tag_name"]&.[](regex, 1)
      end
    end
  end

  # Both are called Kap.app.
  conflicts_with cask: "kap"
  # Recording needs features of macOS 13. The original Kap starts on older versions.
  depends_on macos: :ventura

  app "Kap.app"

  # It has no notarization, so macOS would refuse to open it after each installation and update.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/Kap.app"]
  end

  uninstall quit: "com.dalisoft.kap.gpui"

  # The recordings in ~/Movies/Kaptures stay.
  zap launchctl: "com.dalisoft.kap.gpui",
      trash:     [
        "~/Library/Application Support/com.dalisoft.kap.gpui",
        "~/Library/LaunchAgents/com.dalisoft.kap.gpui.plist",
        "~/Library/Preferences/com.dalisoft.kap.gpui.plist",
        "~/Library/Saved Application State/com.dalisoft.kap.gpui.savedState",
      ]

  caveats <<~EOS
    Kap GPUI is not notarized by Apple. So that it opens without a warning,
    this cask removes the mark of a download (com.apple.quarantine) from it.
    macOS then doesn't check it when it is opened first.
  EOS
end
