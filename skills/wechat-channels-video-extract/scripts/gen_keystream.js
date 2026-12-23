// Generate the 131072-byte Finder video keystream using WeChat's official WASM module.
// Usage: node gen_keystream.js <decode_key/seed> <output_bin>
const fs = require('fs');
const vm = require('vm');
const path = require('path');

const seed = process.argv[2];
const out = process.argv[3];
const libDir = path.join(__dirname, '..', 'lib');
const wasmPath = path.join(libDir, 'wasm_video_decode.wasm');
const jsPath = path.join(libDir, 'wasm_video_decode.js');

let M = {};
let ks = null;
const sandbox = {
  Module: M,
  self: { location: { href: 'file://' + jsPath } },
  VTS_WASM_URL: wasmPath,
  MAX_HEAP_SIZE: 33554432,
  console, setTimeout, clearTimeout, setInterval, clearInterval,
  Date, Promise, Uint8Array, Uint32Array, Float64Array, ArrayBuffer,
  WebAssembly, Math, Error, TypeError, RangeError, String, Number,
  Object, Array, JSON, Response, Function, eval, process, Buffer,
  wasm_isaac_generate: function (ptr, size) {
    const a = new Uint8Array(M.HEAPU8.buffer, ptr, size);
    ks = Buffer.from(a.slice().reverse());
  },
  fetch: async function () {
    const b = fs.readFileSync(wasmPath);
    return new Response(b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength), {
      status: 200,
      headers: { 'Content-Type': 'application/wasm' },
    });
  },
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(jsPath, 'utf8'), sandbox);
M = sandbox.Module;

(async () => {
  const t0 = Date.now();
  while (!M.WxIsaac64 && Date.now() - t0 < 15000) {
    await new Promise((r) => setTimeout(r, 100));
  }
  if (!M.WxIsaac64) throw new Error('WASM init timeout');
  const d = new M.WxIsaac64(String(seed));
  await d.generate(131072);
  await d.delete();
  if (!ks || ks.length !== 131072) throw new Error('Keystream generation failed');
  fs.writeFileSync(out, ks);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
