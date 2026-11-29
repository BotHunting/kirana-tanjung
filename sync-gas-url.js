#!/usr/bin/env node
// Sinkronkan URL deployment GAS (/exec) ke semua file klien.
// Sumber kebenaran: gas-endpoint.txt (satu baris, URL /exec terbaru).
// Pakai: node sync-gas-url.js   (atau: npm run sync:gas)
const fs = require('fs');
const path = require('path');

const root = __dirname;
const endpoint = fs.readFileSync(path.join(root, 'gas-endpoint.txt'), 'utf8').trim();

if (!/^https:\/\/script\.google\.com\/macros\/s\/AKfyc[\w-]+\/exec$/.test(endpoint)) {
  console.error('gas-endpoint.txt tidak berisi URL /exec yang valid.');
  process.exit(1);
}

const TARGETS = [
  'index.html',
  'www/index.html',
  'flutter/lib/config.dart',
];

const URL_RE = /https:\/\/script\.google\.com\/macros\/s\/AKfyc[\w-]+\/exec/g;
let drift = 0;

for (const rel of TARGETS) {
  const file = path.join(root, rel);
  const src = fs.readFileSync(file, 'utf8');
  const matches = src.match(URL_RE) || [];
  const next = src.replace(URL_RE, endpoint);
  if (next === src) {
    console.log('OK    ' + rel + ' (sudah sinkron)');
    continue;
  }
  fs.writeFileSync(file, next);
  drift++;
  console.log('FIXED ' + rel + ' (' + matches.length + ' URL diganti)');
}

console.log(drift ? '\n' + drift + ' file diperbarui.' : '\nSemua file sudah sinkron.');

// Salin endpoint ke www/ agar halaman Capacitor bisa fetch('gas-endpoint.txt')
const wwwCopy = path.join(root, 'www', 'gas-endpoint.txt');
const wwwSrc = fs.existsSync(wwwCopy) ? fs.readFileSync(wwwCopy, 'utf8').trim() : '';
if (wwwSrc !== endpoint) {
  fs.writeFileSync(wwwCopy, endpoint + '\n');
  console.log('SYNC  www/gas-endpoint.txt');
}
