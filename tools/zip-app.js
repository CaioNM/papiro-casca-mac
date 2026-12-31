#!/usr/bin/env node
// Compacta Papiro.app no Windows preservando a permissão de execução do macOS.
// Uso: node zip-app.js <caminho/Papiro.app> <saida.zip>
'use strict';
const fs = require('fs'), path = require('path'), zlib = require('zlib');

const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc32 = buf => { let c = 0xffffffff; for (const b of buf) c = table[(c ^ b) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };

const [app, out] = process.argv.slice(2);
if (!app || !out) { console.error('Uso: node zip-app.js <Papiro.app> <saida.zip>'); process.exit(1); }
const entries = [];
(function walk(dir, name) {
  entries.push({ name: name + '/', data: Buffer.alloc(0), mode: 0o040755 });
  for (const item of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const full = path.join(dir, item.name), rel = name + '/' + item.name;
    if (item.isDirectory()) walk(full, rel);
    else if (item.isFile()) entries.push({ name: rel, data: fs.readFileSync(full), mode: /\/Contents\/MacOS\/[^/]+$/.test(rel) ? 0o100755 : 0o100644 });
    else throw new Error('Tipo de arquivo não suportado: ' + rel);
  }
})(app, path.basename(app));

const parts = [], central = [];
let offset = 0;
for (const e of entries) {
  const name = Buffer.from(e.name.normalize('NFC'), 'utf8');
  const method = e.data.length ? 8 : 0;
  const body = method ? zlib.deflateRawSync(e.data, { level: 9 }) : e.data;
  const crc = crc32(e.data);
  const local = Buffer.alloc(30);
  local.writeUInt32LE(0x04034b50, 0); local.writeUInt16LE(20, 4); local.writeUInt16LE(0x800, 6); local.writeUInt16LE(method, 8);
  local.writeUInt16LE(0x21, 12); local.writeUInt32LE(crc, 14); local.writeUInt32LE(body.length, 18); local.writeUInt32LE(e.data.length, 22); local.writeUInt16LE(name.length, 26);
  const cen = Buffer.alloc(46);
  cen.writeUInt32LE(0x02014b50, 0); cen.writeUInt16LE((3 << 8) | 30, 4); cen.writeUInt16LE(20, 6); cen.writeUInt16LE(0x800, 8); cen.writeUInt16LE(method, 10);
  cen.writeUInt16LE(0x21, 14); cen.writeUInt32LE(crc, 16); cen.writeUInt32LE(body.length, 20); cen.writeUInt32LE(e.data.length, 24); cen.writeUInt16LE(name.length, 28);
  cen.writeUInt32LE((e.mode * 0x10000) >>> 0, 38); cen.writeUInt32LE(offset, 42);
  parts.push(local, name, body); central.push(cen, name);
  offset += 30 + name.length + body.length;
}
const dirSize = central.reduce((n, b) => n + b.length, 0);
const end = Buffer.alloc(22);
end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(entries.length, 8); end.writeUInt16LE(entries.length, 10); end.writeUInt32LE(dirSize, 12); end.writeUInt32LE(offset, 16);
fs.writeFileSync(out, Buffer.concat([...parts, ...central, end]));
console.log('OK ' + out + ' (' + entries.length + ' entradas)');
