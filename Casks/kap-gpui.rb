cask "kap-gpui" do
  arch arm: "aarch64", intel: "x86_64"

  version "4.0.2"
  sha256 arm:   "bf7d2d4b45a259ed876cb5c7b73ce3fba433e98265df95924fe87d1658b77429",
         intel: "bdeaeeca449c4c77f701d7f284b5b05557117af2294000db3f07b9e75c7a8e07"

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
