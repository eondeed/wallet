import { ApiError } from "@eondeed/sdk";
import { getLang, messages } from "./i18n";
import { API_ERROR_EN, kitText, NODE_ERROR_EN } from "./text";

/** 把接口错误说成当前语言。切换语言后重新调用就会跟着变，所以不存成文字。 */
export function apiErrorText(e: unknown): string {
  if (!(e instanceof ApiError)) return e instanceof Error ? e.message : String(e);
  const m = messages(kitText).api;
  if (e.code === "offline") return m.offline;
  if (getLang() === "zh") return e.message || (e.notFound ? m.notFound : m.http(e.status));
  return API_ERROR_EN[e.message] ?? API_ERROR_EN[e.code] ?? m.http(e.status);
}

/**
 * 后端转来的节点错误。原文是中文，英文界面把常见的几种换成英文，其余照原文显示。
 */
export function nodeErrorText(raw: string): string {
  if (getLang() === "zh") return raw;
  return NODE_ERROR_EN.reduce((text, [zh, en]) => text.replace(zh, en), raw);
}
