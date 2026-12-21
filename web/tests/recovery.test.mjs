import assert from "node:assert/strict";
import { readFile, stat } from "node:fs/promises";
import { test } from "node:test";
import { apkPath } from "../components/apk-path.js";
import { translate } from "../lib/site-i18n.js";

const root = new URL("../", import.meta.url);
const read = (path) => readFile(new URL(path, root), "utf8");
const readJson = async (path) => JSON.parse(await read(path));

test("the localized recovery page keeps users in the app and offers the existing APK", async () => {
  const page = await read("app/reset-password/page.js");
  assert.match(page, /Reset your password in the Safra app/);
  assert.match(page, /reopen the original recovery email/);
  assert.match(page, /href=\{apkPath\} download="safra\.apk"/);
  assert.match(page, /referrer: "no-referrer"/);
  assert.doesNotMatch(page, /<(?:form|input|iframe)\b|location\.hash/i);
  assert.equal(apkPath, "/downloads/safra.apk");
  assert.ok((await stat(new URL(`public${apkPath}`, root))).size > 0);
  for (const locale of ["fr", "ar"]) {
    assert.notEqual(translate(locale, "Reset your password in the Safra app"), "Reset your password in the Safra app");
    assert.notEqual(translate(locale, "Forgot password?"), "Forgot password?");
  }
});

test("the public association recognizes release and both team debug certificates", async () => {
  const bundled = await readJson("public/.well-known/assetlinks.json");
  assert.deepEqual(bundled, [{
    relation: ["delegate_permission/common.handle_all_urls"],
    target: {
      namespace: "android_app",
      package_name: "com.safra.app",
      sha256_cert_fingerprints: [
        "D4:67:02:D2:40:1C:D3:F4:CC:67:BA:81:50:78:3D:0E:EB:31:4C:3F:F9:B6:74:E0:07:86:DE:A0:F5:14:10:C0",
        "4D:43:28:19:06:42:71:CD:AF:5B:D2:4C:4A:7A:E6:D2:FF:D5:25:88:BC:13:3F:26:78:98:F7:BD:BD:78:82:85",
        "CE:93:B6:F6:90:15:A3:18:C0:B8:64:D1:53:28:09:15:3E:BB:B8:41:1A:A8:7E:E4:07:77:C1:E4:94:6B:9B:15",
      ],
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
