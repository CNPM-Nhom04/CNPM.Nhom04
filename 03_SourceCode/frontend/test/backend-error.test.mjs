import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import ts from "typescript";
import Module from "node:module";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const filename = fileURLToPath(
  new URL("../lib/server/backend.ts", import.meta.url),
);
const compiled = new Module(filename);
compiled.filename = filename;
compiled.paths = Module._nodeModulePaths(dirname(filename));
compiled._compile(
  ts.transpileModule(fs.readFileSync(filename, "utf8"), {
    compilerOptions: {
      module: ts.ModuleKind.CommonJS,
      target: ts.ScriptTarget.ES2020,
    },
  }).outputText,
  filename,
);
const { upstreamError } = compiled.exports;

test("distinguishes backend processing errors from connection failures", () => {
  assert.match(upstreamError(500), /gặp lỗi khi xử lý dữ liệu/);
  assert.match(upstreamError(502), /Không thể kết nối dịch vụ backend/);
});
