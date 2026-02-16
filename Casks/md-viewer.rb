cask "md-viewer" do
  version "0.1.3"
  sha256 "b61735366c3fe03f3473243a41d5172b4fd85045a79ff4839be5a75266e0f54b"

  url "https://github.com/aberghammer-analytics/md-viewer/releases/download/v#{version}/md-viewer_#{version}_universal.dmg"
  name "md-viewer"
  desc "A minimal, fast CLI tool to view and edit markdown files"
  homepage "https://github.com/aberghammer-analytics/md-viewer"

  app "md-viewer.app"
  binary "#{appdir}/md-viewer.app/Contents/MacOS/md-viewer", target: "md"

  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-cr", "#{appdir}/md-viewer.app"]
  end

  zap trash: [
    "~/Library/Preferences/com.md-viewer.app.plist",
    "~/Library/Saved Application State/com.md-viewer.app.savedState",
  ]
end
