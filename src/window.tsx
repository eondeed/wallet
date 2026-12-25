// 窗口没有系统标题栏，由界面的顶栏代替：按住拖动，双击放大。
// macOS 的红黄绿按钮是系统画的，浮在左上角。Windows 的三个按钮在这里画，在右上角，盖在弹窗上面。
import { invoke } from "@tauri-apps/api/core";
import { getCurrentWindow } from "@tauri-apps/api/window";
import { useEffect, useState } from "react";
import { useM } from "./i18n";
import { isTauri } from "./transport";

/** 界面画好了，让外壳把窗口显示出来。 */
export function showWindow() {
  if (isTauri()) void invoke("ui_ready");
}

// 和系统的一样：10 像素见方，线宽 1 像素。
const GLYPHS = {
  minimize: "M0 5.5h10",
  maximize: "M1.5.5h7a1 1 0 0 1 1 1v7a1 1 0 0 1-1 1h-7a1 1 0 0 1-1-1v-7a1 1 0 0 1 1-1z",
  restore: "M2.5 2.5v-1a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-1M1.5 2.5h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1z",
  close: "M.5.5l9 9m0-9l-9 9",
};

const ACTIONS = {
  minimize: () => getCurrentWindow().minimize(),
  maximize: () => getCurrentWindow().toggleMaximize(),
  restore: () => getCurrentWindow().toggleMaximize(),
  close: () => getCurrentWindow().close(),
};

export function WindowButtons() {
  const m = useM();
  const [maximized, setMaximized] = useState(false);
  useEffect(() => {
    if (!isTauri()) return;
    const w = getCurrentWindow();
    const sync = () => void w.isMaximized().then(setMaximized);
    sync();
    // 不用网页自己的 resize 事件：窗口原本就和屏幕一样大时，最大化前后页面大小不变，它不响。
    const off = w.onResized(sync);
    return () => void off.then((f) => f());
  }, []);
  return (
    <div className="window-buttons">
      {(["minimize", maximized ? "restore" : "maximize", "close"] as const).map((k) => (
        // 和系统的一样，不用 Tab 键走到，点的时候也不抢走输入框的焦点。
        <button
          key={k}
          type="button"
          tabIndex={-1}
          aria-label={m.window[k]}
          title={m.window[k]}
          onMouseDown={(e) => e.preventDefault()}
          onClick={() => isTauri() && void ACTIONS[k]()}
        >
          <svg aria-hidden width={10} height={10} viewBox="0 0 10 10" fill="none" stroke="currentColor">
            <path d={GLYPHS[k]} />
          </svg>
        </button>
      ))}
    </div>
  );
}
