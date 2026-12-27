import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";
import { demoCopy } from "../lib/demo-copy.js";

for (const [role, seconds] of [["travelers", 20], ["agencies", 25]]) {
  test(role + " tour stays small and can start before the entire MP4 arrives", async () => {
    const media = new URL("../public/demo/", import.meta.url);
    const movie = await readFile(new URL(role + ".mp4", media));
    const poster = await readFile(new URL(role + ".webp", media));
    assert.ok(movie.length < 2_000_000, "Keep each film under 2 MB");
    assert.ok(poster.length < 60_000, "Keep the poster under 60 kB");
    assert.equal(poster.toString("ascii", 8, 12), "WEBP");
    assert.equal(movie.toString("ascii", 4, 8), "ftyp");
    const index = movie.indexOf("moov");
    assert.ok(index > 0 && index < movie.indexOf("mdat"), "Encode with +faststart");
    assert.ok(movie.includes("avc1"));
    const header = movie.indexOf("mvhd") + 4;
    assert.ok(header > 4);
    const timescale = header + (movie[header] === 1 ? 20 : 12);
    const ticks = movie[header] === 1
      ? Number(movie.readBigUInt64BE(timescale + 4))
      : movie.readUInt32BE(timescale + 4);
    assert.equal(ticks / movie.readUInt32BE(timescale), seconds);
    for (const copy of Object.values(demoCopy)) assert.equal(copy[role].length * 5, seconds);
  });
}
