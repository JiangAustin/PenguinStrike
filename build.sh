#!/bin/zsh
# 编译并运行 企鹅罢工了（macOS 13.0+）
set -e
cd "$(dirname "$0")"
ARCH="$(uname -m)"
swiftc -O -target "${ARCH}-apple-macos13.0" -Xlinker -dead_strip Sources/*.swift -o PenguinStrike || exit 1
echo "编译成功 ❄︎  用菜单栏的 🐧 图标可以打开设置面板或退出"
./PenguinStrike
