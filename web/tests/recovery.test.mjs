import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";

const root = new URL("../", import.meta.url);
const read = (path) => readFile(new URL(path, root), "utf8");
const readJson = async (path) => JSON.parse(await read(path));

test("the exported recovery page gives app-only instructions and the existing APK download", async () => {
  const html = await read("out/reset-password.html");
  assert.match(html, /<h1[^>]*>Reset your password in the Safra app<\/h1>/);
  assert.match(html, /reopen the original recovery email/);
  assert.match(html, /If your link has expired/);
  assert.match(html, /<a\b[^>]*href="\/downloads\/safra\.apk"[^>]*download="safra\.apk"/);
  assert.match(html, /<meta name="referrer" content="no-referrer"/);
  assert.doesNotMatch(html, /<(?:form|input|iframe)\b|http-equiv="refresh"|location\.hash/i);
});

test("the static association gives URL handling to the signed com.safra.app release only", async () => {
  const bundled = await readJson("out/.well-known/assetlinks.json");
  assert.deepEqual(bundled, await readJson("public/.well-known/assetlinks.json"));
  assert.deepEqual(bundled, [{
    relation: ["delegate_permission/common.handle_all_urls"],
    target: {
      namespace: "android_app",
      package_name: "com.safra.app",
      sha256_cert_fingerprints: ["D4:67:02:D2:40:1C:D3:F4:CC:67:BA:81:50:78:3D:0E:EB:31:4C:3F:F9:B6:74:E0:07:86:DE:A0:F5:14:10:C0"],
    },
  }]);
});

test("hosting serves the association as JSON and disables scripts on the recovery route", async () => {
  const config = await readJson("vercel.json");
  const headersFor = (source) => Object.fromEntries(
    config.headers.find((rule) => rule.source === source).headers.map(({ key, value }) => [key, value]),
  );
  assert.equal(headersFor("/.well-known/assetlinks.json")["Content-Type"], "application/json");
  const recovery = headersFor("/reset-password");
  assert.equal(recovery["Referrer-Policy"], "no-referrer");
  assert.match(recovery["Content-Security-Policy"], /^default-src 'none';/);
  assert.doesNotMatch(recovery["Content-Security-Policy"], /script-src|connect-src/);
  assert.equal(config.redirects, undefined);
});
