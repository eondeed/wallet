#!/usr/bin/env bash
# 检查一个 macOS 安装包：签名完整、架构和最低系统版本正确，后台能用，应用能启动和退出。
#
#   check-macos.sh <dmg> <arm64|x86_64> <截图保存到> [signed]
#
# 会真的启动应用，用临时目录当钱包目录，不碰本机的钱包。截图的位置写 - 就不启动窗口。
# 最后加 signed，表示这是要发布的包：还要有开发者签名和公证凭据，系统按刚下载的样子
# 检查也放行。
set -euo pipefail
dmg="$1" arch="$2" shot="$3" signed="${4:-}"
here="$(cd "$(dirname "$0")" && pwd)"
# 要用真实路径：临时目录在 /var 下，那是个链接，Tauri 不肯从带链接的路径启动后台。
work="$(cd "$(mktemp -d)" && pwd -P)"
pid=""
cleanup() {
  [[ -z "$pid" ]] || kill "$pid" 2>/dev/null || true
  hdiutil detach -quiet "$work/mnt" 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT
die() { echo "错误：$*" >&2; exit 1; }

hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mnt" "$dmg"
[[ -L "$work/mnt/Applications" ]] || die "安装包里没有“应用程序”的快捷方式"
app="$work/EonDeed Wallet.app"
ditto "$work/mnt/EonDeed Wallet.app" "$app"

# 资源没有一起签进去的包，下载后会被报“已损坏”，连“仍要打开”都没有。
codesign --verify --deep --strict "$app"
[[ -f "$app/Contents/_CodeSignature/CodeResources" ]] || die "资源没有签进去"
if [[ "$signed" == signed ]]; then
  xcrun stapler validate -q "$dmg" || die "安装包上没有公证凭据"
  xcrun stapler validate -q "$app" || die "应用上没有公证凭据"
  xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;" "$app"
  verdict="$(spctl --assess --type execute -vv "$app" 2>&1)" || die "系统不放行：$verdict"
  grep -q '^source=Notarized Developer ID$' <<<"$verdict" || die "系统没有认出公证：$verdict"
  xattr -d com.apple.quarantine "$app"
fi
plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }
# window_shown <进程号>：这个进程有没有显示在屏幕上的普通窗口。
window_shown() {
  swift - "$1" <<'SWIFT'
import CoreGraphics
import Foundation
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
exit(windows.contains { "\($0[kCGWindowOwnerPID as String] ?? 0)" == CommandLine.arguments.last && $0[kCGWindowLayer as String] as? Int == 0 } ? 0 : 1)
SWIFT
}
[[ "$(plist LSMinimumSystemVersion)" == 13.0 ]] || die "最低系统版本不对"
main="$app/Contents/MacOS/$(plist CFBundleExecutable)" backend="$app/Contents/MacOS/rwa"
for f in "$main" "$backend"; do
  [[ "$(lipo -archs "$f")" == "$arch" ]] || die "$f 的架构是 $(lipo -archs "$f")"
  min="$(vtool -show-build "$f" | awk '$1 == "minos" || $1 == "version" { print $2; exit }')"
  (( ${min%%.*} <= 13 )) || die "$f 要求 macOS $min"
done
node "$here/check-backend.mjs" "$backend"

done_msg="$(basename "$dmg") 正常，版本 $(plist CFBundleShortVersionString)，$arch"
if [[ "$shot" == - ]]; then echo "$done_msg"; exit; fi

mkdir "$work/home"
RWA_HOME="$work/home" "$main" &
pid=$!
sleep 12
kill -0 "$pid" 2>/dev/null || die "应用启动后退出了"
screencapture -x "$shot" || echo "截不了图"
window_shown "$pid" || die "应用没有显示窗口"
child="$(pgrep -P "$pid" -x rwa)" || die "应用没有启动钱包后台"
kill "$pid"
wait "$pid" 2>/dev/null || true
pid=""
for _ in $(seq 50); do kill -0 "$child" 2>/dev/null || { child=""; break; }; sleep 0.1; done
[[ -z "$child" ]] || die "应用退出后，钱包后台还在运行"
echo "$done_msg"
