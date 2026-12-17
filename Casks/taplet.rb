cask "taplet" do
  version "1.0.0"
  sha256 "21902d5ebf6822487d3d830d9461a455304814b9bc67d5d43d270605a20884a8"

  url "https://github.com/fxph35/Taplet/releases/download/v#{version}/Taplet-#{version}.dmg"
  name "Taplet"
  desc "Double-tap modifier keys to launch apps, send shortcuts, or open URLs"
  homepage "https://github.com/fxph35/Taplet"

  depends_on macos: :ventura

  app "Taplet.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/Taplet.app"],
        writable_paths: ["Taplet.app"],
        writable_base:  :appdir
  end

  zap trash: "~/Library/Preferences/pq.taplet.keys.plist"
end
