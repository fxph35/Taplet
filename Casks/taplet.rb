cask "taplet" do
  version "1.0.1"
  sha256 "0aa6e17441bd30681d852bb3821d83ba7c2798363fd2909a287e54b744495e91"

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
