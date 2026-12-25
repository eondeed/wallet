// 只在测试里用。
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

// 词典、演示数据和测试里可以有中文。
const SKIP = /(\/i18n\/|\/text\.ts$|\/mock\.ts$|\.test\.tsx?$)/;
// 两种语言下都照原样显示的名字。
const NAMES = ["中文", "Language / 语言", "EonDeed 恒契链"];

function stripComments(code: string): string {
  return code.replace(/\/\*[\s\S]*?\*\//g, (c) => c.replace(/[^\n]/g, "")).replace(/(^|\s)\/\/.*$/gm, "$1");
}

/** 找出一个目录里词典以外的中文。界面文字都要放进词典，英文界面才不会露出中文。 */
export function hanOutsideDictionaries(dir: string): { files: number; found: string[] } {
  const found: string[] = [];
  let files = 0;
  for (const name of readdirSync(dir, { recursive: true, encoding: "utf8" })) {
    if (!/\.tsx?$/.test(name) || SKIP.test(`/${name.replaceAll("\\", "/")}`)) continue;
    files++;
    stripComments(readFileSync(join(dir, name), "utf8"))
      .split("\n")
      .forEach((line, i) => {
        // 给开发者看的内部断言，不会显示在界面上。
        if (line.includes("throw new Error(")) return;
        const rest = NAMES.reduce((s, n) => s.replace(n, ""), line);
        if (/\p{Script=Han}/u.test(rest)) found.push(`${name}:${i + 1}  ${line.trim()}`);
      });
  }
  return { files, found };
}
