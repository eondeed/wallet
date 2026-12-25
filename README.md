# EonDeed Desktop Wallet

**Fudan University · Distributed Systems (SOFT620028) · Student ID 25263050046 · 陶莉**

[![Wallet version](https://img.shields.io/github/package-json/v/eondeed/wallet?label=wallet)](package.json) [![macOS and Windows](https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-23558A)](https://www.eondeed.com) [![Node.js 22](https://img.shields.io/badge/Node.js-22-417E38?logo=nodedotjs&logoColor=white)](package.json)

[简体中文](README.zh-CN.md) · [Integration guide](https://docs.eondeed.com/en/) · [Website](https://www.eondeed.com) · [Explorer](https://explorer.eondeed.com) · [TypeScript SDK](https://github.com/eondeed/sdk) · [CI](https://github.com/eondeed/wallet/actions/workflows/check.yml)

[Download EonDeed Wallet](https://www.eondeed.com) for macOS or Windows. Register an account, send and receive test coins, issue, transfer and redeem warehouse receipts, and verify their encrypted off-chain documents.

To try the testnet, create an account and back up the key file before you [claim test coins](https://www.eondeed.com/faucet). Register the account once. Look up the transaction ID in the [block explorer](https://explorer.eondeed.com) to confirm registration. Use only test data and keep the key file and password safe.

## Architecture

```text
src/            Vite and React interface, with translations in src/i18n/
src-tauri/      Rust and Tauri shell
main.go         Wallet backend entry point, implemented in walletapp/
chain/          Chain submodule shared with the CLI for keys, signing, document packages and audits
packages/       UI packages shared with the website and explorer through web-kit
scripts/        Backend builds, installer checks and end-to-end tests against a node
```

Only the Go backend holds the keys. The interface passes a password through the shell to the backend, which uses it in memory, excludes it from logs and persistent storage, and locks automatically after a period of inactivity.

```text
WebView       Six shell commands and window controls for dragging and maximizing.
              No direct network or file access.
   ⇅ Tauri IPC
Rust shell    Starts and monitors the backend, forwards messages and opens file pickers.
   ⇅ stdin and stdout, one JSON message per line (walletapp/serve.go)
Go backend    rwa serve --stdio handles the keystore, signing, document packages and audits.
```

## Get the source

Clone the wallet with its [chain submodule](https://github.com/eondeed/eondeed).

```bash
git clone --recurse-submodules https://github.com/eondeed/wallet.git
cd wallet
```

If `chain/` is empty in an existing checkout, initialize it from the wallet root.

```bash
git submodule update --init --recursive
```

## Run locally

Use Node.js 22, pnpm 10 and Go. Building the native shell also requires Rust.

```bash
pnpm install
```

Preview the UI with a mock backend. The lock screen shows the demo password hint. This mode needs neither Rust nor a running node.

```bash
pnpm dev:mock
```

Append `?lang=zh` to the demo URL for the Chinese unlock screen or `?fresh&lang=zh` for account creation and backup. After sign-in, switch accounts at the bottom of the sidebar. Receipt and address book searches filter only the loaded records. Press Esc to clear a filter.

Start the desktop app to build the Go backend and then the native shell. The first shell build may take several minutes.

```bash
pnpm tauri dev
```

On macOS, build an application bundle in `src-tauri/target/release/bundle/macos/`. A local build connects to a local node by default.

```bash
pnpm tauri build
```

The desktop and command-line wallets share `~/.rwa`. Set `RWA_HOME` before launch to use a different data directory. Change the node and explorer endpoints in **Settings**. An upgrade preserves previously saved endpoints.

## Run checks

Run the frontend checks and the Go checks from the wallet root.

```bash
pnpm typecheck && pnpm test && pnpm build
```

```bash
go vet ./... && go test ./...
```

The end-to-end test starts `rwad` and `rwascan` from `chain/`, then exercises account registration, receipt issuance, transfer, redemption and audit through the wallet backend. It compares each step with the command-line wallet and checks the `rwascan` API.

```bash
scripts/ui_e2e.sh
```

## Update the chain dependency

The `chain/` submodule pins a specific commit. To update it, run the following command.

```bash
git submodule update --remote chain
```

Run `go mod tidy` if dependencies changed. When receipt templates change, copy `chain/internal/doctemplate/templates.json` to `src/templates.json`. Add English translations of new errors in `walletapp/messages_en.go`. Tests check both files. Repeat the checks above and commit the updated submodule reference with the corresponding changes.

## Maintain the interface

- The [shared package guide](packages/README.md) covers colors, logos, layout, translation and how to update `packages/`.
- Give longer workflows such as receipt issuance and package verification a full page. Use dialogs for short tasks. Put warnings the user must read before signing at the top of the summary.
- Check the app in the system WebView. On macOS, WebKit can render collapsed translucent table borders twice or show today's date in an empty input. Chrome can miss both issues.
- The top bar replaces the native title bar. macOS draws window controls at the upper left. On Windows, `src/window.tsx` draws them at the upper right. Append `?os=windows` to preview the Windows layout on a Mac.
- The backend and node report errors in Chinese. The backend adds translations from `walletapp/messages_en.go`. If a node error has no translation, the English interface shows the original Chinese message.
- The welcome and unlock screens show the receipt stack from `src/stack.tsx`, styled by `.receipt-*` rules in `src/index.css`. A receipt drops onto the stack, a blue-gray signature appears, the two halves of the vermilion seal meet and stamp the page, then the stack settles. Reduced motion disables this animation.
- Tests list Chinese heading characters missing from the Noto Sans SC subset. Install the font tools with `pip install fonttools brotli` and rebuild the subset from a local variable font.

  ```bash
  pnpm font ~/Library/Fonts/NotoSansSC-VariableFont_wght.ttf
  ```

- Edit `src-tauri/icons/source.svg` and regenerate the icons. The generator also creates mobile and Windows Store sizes. Keep only the files listed in `tauri.conf.json`.

  ```bash
  pnpm tauri icon src-tauri/icons/source.svg
  ```

## Installers

For a local build, set the node to `https://rpc.eondeed.com` and the explorer to `https://explorer.eondeed.com` in **Settings** to connect to the testnet.

The [website](https://www.eondeed.com) offers macOS installers for Apple silicon and Intel, plus a Windows installer. The Windows installer is unsigned and Windows may show a security warning on first launch.
