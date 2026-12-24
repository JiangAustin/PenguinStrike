#!/bin/zsh
# 将 PenguinStrike.app 编译打包为通用二进制（macOS 13.0+，Apple Silicon + Intel）到 ~/Applications（或 $1 指定的目录）。
# 双击 PenguinStrike.app 就开始下雪；菜单栏 🐧 图标可打开控制面板。
set -euo pipefail
cd "$(dirname "$0")"

DEST="${1:-$HOME/Applications}"
APP="$DEST/PenguinStrike.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp LICENSE "$APP/Contents/Resources/LICENSE"

swiftc -O -target arm64-apple-macos13.0 -Xlinker -dead_strip Sources/*.swift -o "$APP/Contents/MacOS/PenguinStrike_arm64"
swiftc -O -target x86_64-apple-macos13.0 -Xlinker -dead_strip Sources/*.swift -o "$APP/Contents/MacOS/PenguinStrike_x86_64"
lipo -create -output "$APP/Contents/MacOS/PenguinStrike" \
    "$APP/Contents/MacOS/PenguinStrike_arm64" \
    "$APP/Contents/MacOS/PenguinStrike_x86_64"
rm -f "$APP/Contents/MacOS/PenguinStrike_arm64" "$APP/Contents/MacOS/PenguinStrike_x86_64"
strip -x "$APP/Contents/MacOS/PenguinStrike"

if [ -f "assets/AppIcon.icns" ]; then
    cp -f "assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
if [ -f "assets/screensaver_bg.jpg" ]; then
    cp -f "assets/screensaver_bg.jpg" "$APP/Contents/Resources/screensaver_bg.jpg"
fi

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key>
	<string>企鹅罢工了</string>
	<key>CFBundleDisplayName</key>
	<string>企鹅罢工了</string>
	<key>CFBundleExecutable</key>
	<string>PenguinStrike</string>
	<key>CFBundleIdentifier</key>
	<string>io.github.JiangAustin.PenguinStrike</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>CFBundleShortVersionString</key>
	<string>0.2.0</string>
	<key>CFBundleVersion</key>
	<string>0.2.0</string>
	<key>CFBundleDevelopmentRegion</key>
	<string>zh_CN</string>
	<key>CFBundleLocalizations</key>
	<array>
		<string>zh_CN</string>
	</array>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
	<key>LSUIElement</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

codesign --force --sign - --identifier "io.github.JiangAustin.PenguinStrike" "$APP"

echo "❄︎ 已生成通用安装包（macOS 13.0+ · Apple Silicon + Intel）：$APP"
echo "   双击它（或运行 open \"$APP\"）就可以下雪了。"
