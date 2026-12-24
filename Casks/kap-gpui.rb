cask "kap-gpui" do
  arch arm: "aarch64", intel: "x86_64"

  version "4.0.0"
  sha256 arm:   "ffc4a8c1eddd3b3b4e9a93912b24ab34384d10222d9c3429452397851da09e17",
         intel: "dbd165ee1a55a361a37b8bde811a699eb5c9d36c15c5ea2f849186f68ebb71f4"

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
    Kap GPUI is not notarized by Apple. If macOS refuses to open it, go to
      System Settings > Privacy & Security
    and choose "Open Anyway". macOS can ask for the screen recording
    permission again after an update.
  EOS
end
