import { hanOutsideDictionaries } from "@eondeed/kit/testing";
import { expect, it } from "vitest";

it("词典之外的源码没有中文", () => {
  const { files, found } = hanOutsideDictionaries(import.meta.dirname);
  expect(files).toBeGreaterThan(10);
  expect(found).toEqual([]);
});
