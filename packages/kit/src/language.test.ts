import { join } from "node:path";
import { expect, it } from "vitest";
import { hanOutsideDictionaries } from "./testing";

it.each(["kit", "ui"])("%s：词典之外的源码没有中文", (name) => {
  const { files, found } = hanOutsideDictionaries(join(import.meta.dirname, "../..", name, "src"));
  expect(files).toBeGreaterThan(3);
  expect(found).toEqual([]);
});
