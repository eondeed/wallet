# 三个界面的共用包

[官网](https://www.eondeed.com)、[区块浏览器](https://github.com/eondeed/explorer)和[桌面钱包](https://github.com/eondeed/wallet)共用的代码。查询链上数据用的类型和接口在 [`@eondeed/sdk`](https://github.com/eondeed/sdk)，不在这里。

```
kit/                 当前语言、格式化、共用文字、演示数据
ui/                  设计令牌、logo 和组件；brand/ 是 logo 的 SVG 原件
tsconfig.base.json   三个应用共用的 TypeScript 设置
```

## 怎么改

区块浏览器和桌面钱包的 `packages/` 目录都是这个仓库的一份拷贝，用 `git subtree` 同步，跟着应用一起提交。这个仓库自己不能运行，改动都在某个应用里做：

1. 在应用的 `packages/` 里改，提交。应用的测试包含这里的全部测试。
2. 有写入权限时，在那个应用里运行 `pnpm kit:push`，把改动送回这个仓库。提示 `fetch first` 是因为别的应用先推过，先 `pnpm kit:pull` 再推。
3. 在另一个应用里运行 `pnpm kit:pull`，取到新的一份，再跑一遍检查。

`package.json` 里写着 `catalog:` 的依赖，版本由各应用的 `pnpm-workspace.yaml` 决定，这样应用和共用包装的是同一份。React 装了两份，页面会报错；`@eondeed/sdk` 装了两份，认不出它抛的错误。

## 颜色和 logo

颜色都从 logo 来，定义在 `ui/src/styles.css`，深浅两套：

- 墨蓝做底和正文，主按钮用中性色（深色主题下暖白，浅色主题下墨蓝）。
- 朱红只用在三处：logo、双签、当前导航项的图标。焦点框用正文色，红框会被看成出错。
- ML-DSA-44 签名是墨蓝灰，SLH-DSA 签名是朱红。单签仓单只有前一种，双签仓单两种都有。
- 错误用玫红，并且总带图标，不与朱红混淆。

logo 用 `@eondeed/ui` 的 `Mark`（只有图形）和 `Logo`（横版，中文界面带“恒契链”），不要另外画。保持等比，四周至少留图形高度的四分之一，不加阴影和描边，小尺寸只用 `Mark`。

三个界面都显示课程设计署名：官网、领取页和区块浏览器在顶栏，钱包在欢迎、解锁和建户页左下角，登录后隐藏。组件为 `CourseIdentity`，课程名与署名在 `ui/src/i18n/course.ts`。校徽取自[复旦大学标识系统](https://www.fudan.edu.cn/bsxt/)，原图是 `ui/brand/fudan-emblems.png`，页面只显示左侧蓝色校徽。

## 版式

三个界面一致：不套卡片，靠 1px 的横线和整条换底色分区；标题用粗体大字；字段是名称在左、值在右，一行一条线；填色的块不描边；字号跟着窗口走。规则写在各应用的 `src/index.css` 里，改字号基准、标题字或字段行时各应用一起改。

中文标题用 Noto Sans SC 粗体，和 logo 里的“恒契链”同一款字，只裁出用到的字，放在各应用的 `src/fonts/heading.woff2`。加了新的字，应用的测试会列出缺哪些，按那边的说明重新裁一次。

## 中英文

界面文字都在词典里：应用的在各自的 `src/i18n/`，共用的在 `kit/src/text.ts` 和 `ui/src/text.ts`。英文的类型取自中文，漏译一条类型检查就过不去。词典以外写了中文，测试会失败（`kit/src/testing.ts`）。

钱包和浏览器默认英文，官网默认中文，都不看系统语言；在界面里选过就用选的。
