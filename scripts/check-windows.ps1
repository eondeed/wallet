# 检查 Windows 安装包：静默安装，后台能用，应用能启动和退出，最后卸载。
# 会真的安装和卸载，只在 GitHub Actions 的机器上运行。
#
#   check-windows.ps1 <setup.exe> <截图保存到>
param([string]$Setup, [string]$Shot)
$ErrorActionPreference = "Stop"

Start-Process $Setup -ArgumentList "/S" -Wait
$dir = "$env:LOCALAPPDATA\EonDeed Wallet"
$main = "$dir\eondeed-wallet.exe"
foreach ($f in $main, "$dir\rwa.exe") { if (-not (Test-Path $f)) { throw "没有装上 $f" } }
# 用到了要另外安装的 VC 运行库的话，干净的电脑上打不开。
if ([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($main)) -match "VCRUNTIME140") { throw "应用依赖 VC 运行库" }

node "$PSScriptRoot\check-backend.mjs" "$dir\rwa.exe"
if ($LASTEXITCODE -ne 0) { throw "钱包后台不正常" }

$env:RWA_HOME = Join-Path $env:RUNNER_TEMP "wallet-home"
$app = Start-Process $main -PassThru
Start-Sleep 15
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$area = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$work = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$image = New-Object Drawing.Bitmap $area.Width, $area.Height
[Drawing.Graphics]::FromImage($image).CopyFromScreen($area.Location, [Drawing.Point]::Empty, $area.Size)
$image.Save($Shot)
# 任务栏上要有应用自己的图标，不能是系统的默认图标。只有它是朱红色的，所以数这个颜色的点。
$red = 0
for ($y = $work.Bottom; $y -lt $area.Height; $y++) {
  for ($x = 0; $x -lt $area.Width; $x++) {
    $c = $image.GetPixel($x, $y)
    if ($c.R -gt 225 -and $c.G -gt 60 -and $c.G -lt 135 -and $c.B -gt 40 -and $c.B -lt 120) { $red++ }
  }
}
if ($red -lt 20) { throw "任务栏上没有应用的图标" }

$app.Refresh()
if ($app.HasExited) { throw "应用启动后退出了" }
if ($app.MainWindowTitle -ne "EonDeed") { throw "窗口标题不对：$($app.MainWindowTitle)" }
# 窗口要整个落在任务栏以外的区域里，不然下面的按钮会被挡住。四边的阴影算在窗口里，放宽 12 像素。
Add-Type -Namespace Win -Name Api -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
[StructLayout(LayoutKind.Sequential)] public struct Point { public int X, Y; }
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr window, ref Point point);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, int x, int y, uint data, UIntPtr extra);
'@
$r = New-Object Win.Api+Rect
[void][Win.Api]::GetWindowRect($app.MainWindowHandle, [ref]$r)
Write-Host "窗口 $($r.Left),$($r.Top) 到 $($r.Right),$($r.Bottom)，可用区域 $($work.Width)x$($work.Height)"
if ($r.Left -lt -12 -or $r.Top -lt -12 -or $r.Right -gt $work.Right + 12 -or $r.Bottom -gt $work.Bottom + 12) { throw "窗口超出了屏幕" }
$page = New-Object Win.Api+Rect
$corner = New-Object Win.Api+Point
[void][Win.Api]::GetClientRect($app.MainWindowHandle, [ref]$page)
[void][Win.Api]::ClientToScreen($app.MainWindowHandle, [ref]$corner)
if ($corner.Y - $r.Top -gt 2) { throw "窗口还带着系统标题栏" }
$backend = @(Get-CimInstance Win32_Process -Filter "Name='rwa.exe'")
if ($backend.Count -ne 1 -or $backend[0].ParentProcessId -ne $app.Id) { throw "应用没有启动钱包后台" }
if ((Get-Process -Id $backend[0].ProcessId).MainWindowHandle -ne 0) { throw "钱包后台弹出了命令行窗口" }

# 关闭按钮是界面自己画的，在右上角。用鼠标点它。
[void][Win.Api]::SetCursorPos($corner.X + $page.Right - 23, $corner.Y + 30)
Start-Sleep 1
foreach ($press in 2, 4) { [Win.Api]::mouse_event($press, 0, 0, 0, [UIntPtr]::Zero) }
if (-not $app.WaitForExit(10000)) { throw "点了关闭按钮，应用没有退出" }
Start-Sleep 3
if (Get-Process rwa -ErrorAction SilentlyContinue) { throw "应用退出后，钱包后台还在运行" }

Start-Process "$dir\uninstall.exe" -ArgumentList "/S" -Wait
for ($i = 0; $i -lt 30 -and (Test-Path $main); $i++) { Start-Sleep 1 }
if (Test-Path $main) { throw "卸载后文件还在" }
Write-Host "$(Split-Path $Setup -Leaf) 正常"
