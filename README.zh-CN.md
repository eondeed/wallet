# EonDeed 桌面钱包

**复旦大学 · 分布式系统（SOFT620028） · 学号 25263050046 · 姓名 陶莉**

[![Wallet version](https://img.shields.io/github/package-json/v/eondeed/wallet?label=wallet)](package.json) [![macOS and Windows](https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-23558A)](https://www.eondeed.com) [![Node.js 22](https://img.shields.io/badge/Node.js-22-417E38?logo=nodedotjs&logoColor=white)](package.json)

[English](README.md) · [接入文档](https://docs.eondeed.com/zh/) · [官网](https://www.eondeed.com) · [区块浏览器](https://explorer.eondeed.com) · [TypeScript SDK](https://github.com/eondeed/sdk) · [自动检查](https://github.com/eondeed/wallet/actions/workflows/check.yml)

登记账户、收付款，签发、转让和核销仓单，核验仓单的链下资料。有 macOS 和 Windows 两种安装包，在[官网](https://www.eondeed.com)下载。

体验测试网时，请先创建账户并备份密钥文件，再[领取测试币](https://www.eondeed.com/faucet)。每个账户只需登记一次，可在[区块浏览器](https://explorer.eondeed.com)按交易 ID 查询登记结果。仅使用测试资料，并妥善保管密钥文件和口令。

## 钱包架构

```text
src/            界面，Vite + React。文字在 src/i18n/
src-tauri/      外壳，Rust + Tauri
main.go         钱包后台的入口，实现在 walletapp/
chain/          链的代码，eondeed/eondeed 的子模块。密钥库、签名、资料包和审计直接用它的，和命令行钱包是同一份
packages/       和官网、区块浏览器共用的界面包，来自 eondeed/web-kit
scripts/        编后台、检查安装包、对着真的链走一遍
```

钱包分三层，密钥只在最里面一层：

```text
界面（WebView）       不能联网，不能读写文件，只能调外壳的六个命令，以及拖动和放大窗口
   ⇅ Tauri IPC
外壳（Rust）          启动并看管钱包后台，来回转发消息，弹选文件的对话框
   ⇅ 标准输入输出，一行一条 JSON（walletapp/serve.go）
钱包后台（Go）        rwa serve --stdio：密钥库、签名、资料包、审计
```

口令从界面经外壳传给后台，只在后台的内存里用，不落盘、不写日志。闲置一段时间后台自动上锁。

## 取代码

```bash
git clone --recurse-submodules https://github.com/eondeed/wallet.git
cd wallet
```

如果已有本地仓库，但 `chain/` 为空，请在钱包仓库根目录运行以下命令。

```bash
git submodule update --init --recursive
```

## 开发

使用 Node.js 22、pnpm 10 和 Go。编译桌面外壳还需要 Rust。

```bash
pnpm install
```

预览界面时可使用模拟后端，无需安装 Rust 或启动节点。锁屏会显示演示口令提示。

```bash
pnpm dev:mock
```

在演示地址后加 `?lang=zh` 可直接进入中文解锁页，`?fresh&lang=zh` 可查看首次建户和备份流程。登录后从侧栏底部切换账户。仓单和地址簿的搜索仅筛选已加载的数据，按 Esc 清空筛选。

启动桌面钱包时，系统会先编译 Go 后端，再编译桌面外壳。首次编译外壳可能需要几分钟。

```bash
pnpm tauri dev
```

打成 macOS 的 `.app`，结果在 `src-tauri/target/release/bundle/macos/`。这样打的包默认连接本地节点。

```bash
pnpm tauri build
```

钱包的数据目录默认是 `~/.rwa`，和命令行钱包共用。想用别的目录，启动前设环境变量 `RWA_HOME`。节点地址和区块浏览器地址在钱包的“设置”里改。装过旧版、保存过设置的，换成新安装包后仍用原来的地址。

## 检查

```bash
pnpm typecheck && pnpm test && pnpm build
```

```bash
go vet ./... && go test ./...
```

对着真的节点走一遍主线：用 `chain/` 里的代码起 `rwad` 和 `rwascan`，让钱包后台登记、签发、转让、核销、审计，每一笔和命令行钱包对照，再核对 `rwascan` 的接口。

```bash
scripts/ui_e2e.sh
```

## 更新链的代码

`chain/` 固定在一个提交上，不会自己跟着变。要更新到新提交，请运行以下命令。

```bash
git submodule update --remote chain
```

再跑一遍上面的检查，把 `chain` 的变化一起提交。链的依赖变过的话，先运行 `go mod tidy`。仓单模板改过的话，把 `chain/internal/doctemplate/templates.json` 复制到 `src/templates.json`。多了新的错误说明，就在 `walletapp/messages_en.go` 补上英文。两样漏了测试都会失败。

## 维护约定

- 颜色、logo、版式和中英文的规则三个界面共用，写在 [packages/README.md](packages/README.md)，那里也写了怎么改 `packages/`。
- 内容多的流程（签发仓单、核验资料包）占一整页，弹窗只放几步就完的操作。签之前一定要看到的警告放在摘要最前面。
- 改完后要在系统 WebView 中检查窗口。macOS 使用与 Safari 相同的 WebKit，有些差别在 Chrome 里看不出来。合并边框的表格会把半透明的线画两遍，没填的日期框会显示今天的日期。
- 窗口没有系统标题栏，由界面的顶栏代替。macOS 的窗口按钮由系统画在左上角，Windows 的由 `src/window.tsx` 画在右上角。演示时在地址后面加 `?os=windows`，在 Mac 上也能看 Windows 的版式。
- 钱包后台和节点的说明是中文的。后台按 `walletapp/messages_en.go` 的对照表给每条说明附上英文。表里没有的节点内部错误，英文界面会显示中文原文。
- 欢迎页和解锁页右侧的仓单动画在 `src/stack.tsx`，样式在 `src/index.css` 的 `.receipt-*`。新仓单落到一叠上，签字用墨蓝灰，朱印的左右两半合拢后压下，再整叠下沉一层。系统设了减少动态效果时不动。
- 标题用的思源黑体只带用到的字。词典里有了新的字，测试会列出缺哪些，这时重新裁一次（先 `pip install fonttools brotli`）：

  ```bash
  pnpm font ~/Library/Fonts/NotoSansSC-VariableFont_wght.ttf
  ```

- 图标改 `src-tauri/icons/source.svg`，再重新生成。它会多生成手机和 Windows 商店用的尺寸，仓库里只留 `tauri.conf.json` 列出的几个。

  ```bash
  pnpm tauri icon src-tauri/icons/source.svg
  ```

## 安装包

本地构建使用本机节点。需要连接测试网时，在钱包设置中将节点地址改为 `https://rpc.eondeed.com`，区块浏览器地址改为 `https://explorer.eondeed.com`。

[官网](https://www.eondeed.com)提供 macOS 和 Windows 安装包。macOS 版支持 Apple 芯片和 Intel 处理器。Windows 安装包未签名，首次打开时系统可能显示安全提示。
