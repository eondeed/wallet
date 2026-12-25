#!/usr/bin/env bash
# 检查一个要发布的 macOS 安装包：签名和公证有效，架构和最低系统版本正确，后台能用，应用能启动
# 和退出。
#
#   check-macos.sh <dmg> <arm64|x86_64>
#
# 会真的打开应用几秒，用临时目录当钱包目录，不碰本机的钱包。
set -euo pipefail
dmg="$1" arch="$2"
here="$(cd "$(dirname "$0")" && pwd)"
# 要用真实路径：临时目录在 /var 下，那是个链接，Tauri 不肯从带链接的路径启动后台。
# 分两步取：写成一行的话，临时目录没建成时 cd 会留在当前目录，收尾就把当前目录删了。
work="$(mktemp -d)"
work="$(cd "$work" && pwd -P)"
pid=""
cleanup() {
  [[ -z "$pid" ]] || kill "$pid" 2>/dev/null || true
  hdiutil detach -quiet "$work/mnt" 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT
die() { echo "错误：$*" >&2; exit 1; }
# wait_window <进程号>：等它的窗口显示到屏幕上，最多 20 秒。
wait_window() {
  swift - "$1" <<'SWIFT'
import CoreGraphics
import Foundation
for _ in 0..<40 {
  let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
  if windows.contains(where: { "\($0[kCGWindowOwnerPID as String] ?? 0)" == CommandLine.arguments.last && $0[kCGWindowLayer as String] as? Int == 0 }) { exit(0) }
  usleep(500_000)
}
exit(1)
SWIFT
}

hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mnt" "$dmg"
[[ -L "$work/mnt/Applications" ]] || die "安装包里没有“应用程序”的快捷方式"
app="$work/EonDeed Wallet.app"
ditto "$work/mnt/EonDeed Wallet.app" "$app"

# 资源没有一起签进去的包，下载后会被报“已损坏”，连“仍要打开”都没有。
codesign --verify --deep --strict "$app"
[[ -f "$app/Contents/_CodeSignature/CodeResources" ]] || die "资源没有签进去"
xcrun stapler validate -q "$dmg" || die "安装包上没有公证凭据"
xcrun stapler validate -q "$app" || die "应用上没有公证凭据"
# 做上刚从网上下载的标记，看系统放不放行。
xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;" "$app"
verdict="$(spctl --assess --type execute -vv "$app" 2>&1)" || die "系统不放行：$verdict"
[[ "$verdict" == *"source=Notarized Developer ID"* ]] || die "系统没有认出公证：$verdict"
xattr -d com.apple.quarantine "$app"

plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }
[[ "$(plist LSMinimumSystemVersion)" == 13.0 ]] || die "最低系统版本不对"
main="$app/Contents/MacOS/$(plist CFBundleExecutable)" backend="$app/Contents/MacOS/rwa"
for f in "$main" "$backend"; do
  [[ "$(lipo -archs "$f")" == "$arch" ]] || die "$f 的架构是 $(lipo -archs "$f")"
  min="$(vtool -show-build "$f" | awk '$1 == "minos" || $1 == "version" { print $2; exit }')"
  (( ${min%%.*} <= 13 )) || die "$f 要求 macOS $min"
  # 打包的这台机器上装了开发工具，别人的没有。
  libs="$(otool -L "$f" | awk 'NR > 1 && $1 !~ "^(/usr/lib|/System/Library)/" { print $1 }')"
  [[ -z "$libs" ]] || die "$f 用到了系统以外的库：$libs"
  ! LC_ALL=C grep -aqF "$HOME" "$f" || die "$f 里带着本机的路径 $HOME"
done
node "$here/check-backend.mjs" "$backend"

mkdir "$work/home"
RWA_HOME="$work/home" "$main" &
pid=$!
wait_window "$pid" || die "应用没有显示窗口"
sleep 3
kill -0 "$pid" 2>/dev/null || die "应用启动后退出了"
child="$(pgrep -P "$pid" -x rwa)" || die "应用没有启动钱包后台"
kill "$pid"
wait "$pid" 2>/dev/null || true
pid=""
for _ in $(seq 50); do kill -0 "$child" 2>/dev/null || { child=""; break; }; sleep 0.1; done
[[ -z "$child" ]] || die "应用退出后，钱包后台还在运行"
echo "$(basename "$dmg") 正常，版本 $(plist CFBundleShortVersionString)，$arch"
