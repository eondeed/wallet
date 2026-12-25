import { DEFAULT_LANG, getLang, setLang, type Lang } from "@eondeed/kit";
import "@eondeed/ui/fonts";
import "./index.css";

import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import { HashRouter } from "react-router";
import { App, Fatal } from "./App";
import { trackTabbing } from "./focus";
import { currentMessages } from "./i18n";
import { errorText, Toasts } from "./kit";
import { WalletProvider } from "./store";
import { createTauriTransport, isTauri, type Transport } from "./transport";
import type { AppInfo } from "./types";
import { showWindow, WindowButtons } from "./window";

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      // 链上的数据由后台的通知触发刷新，平时不定时重取。
      staleTime: 15_000,
      refetchOnWindowFocus: false,
      retry: 1,
    },
  },
});

const root = createRoot(document.getElementById("root") as HTMLElement);
const html = document.documentElement;

async function boot() {
  trackTabbing();
  // 窗口按钮在哪一边因系统而异，样式按它区分。
  html.dataset.os = navigator.userAgent.includes("Windows") ? "windows" : "mac";
  // 设置还没读到，先用默认语言。
  setLang(DEFAULT_LANG);
  let t: Transport;
  if (isTauri()) {
    t = await createTauriTransport();
  } else if (import.meta.env.VITE_MOCK === "1") {
    // 演示时在地址后面加 ?fresh，可以看第一次打开钱包的欢迎页；加 ?lang=zh 用中文打开。
    // 加 ?drop=received 或 ?drop=lost，第一次提交会断线：前者节点其实收到了，后者没有。
    // 加 ?os=windows 或 ?os=mac，看另一个系统上的版式。
    const q = new URLSearchParams(location.search);
    html.dataset.os = q.get("os") ?? html.dataset.os;
    const lang = q.get("lang");
    if (lang === "zh" || lang === "en") setLang(lang satisfies Lang);
    t = (await import("./mock")).createMockTransport({ fresh: q.has("fresh"), lang: getLang(), drop: q.get("drop") });
  } else {
    const m = currentMessages().fatal;
    root.render(<Fatal title={m.needApp} detail={m.needAppDetail} />);
    return;
  }
  if (html.dataset.os === "windows") {
    // 单独挂一个根。页面出错、整个没了的时候，窗口也还关得掉。
    createRoot(document.body.appendChild(document.createElement("div"))).render(<WindowButtons />);
  }
  let info: AppInfo;
  try {
    info = await t.call("app.info");
  } catch (e) {
    root.render(<Fatal title={currentMessages().fatal.backendDown} detail={errorText(e)} />);
    return;
  }
  html.dataset.theme = info.settings.theme;
  setLang(info.settings.lang || DEFAULT_LANG);
  root.render(
    <StrictMode>
      <QueryClientProvider client={queryClient}>
        <HashRouter>
          <WalletProvider t={t} info={info}>
            <App />
            <Toasts />
          </WalletProvider>
        </HashRouter>
      </QueryClientProvider>
    </StrictMode>,
  );
}

void boot().finally(showWindow);
