# AGENTS.md

Baca dulu sebelum bekerja di repo ini:

- `docs/spec.md` — spesifikasi produk, modul, roles/permissions, aturan bisnis.
- `docs/architecture.md` — struktur direktori, backend GAS, integrasi klien, alur deploy, gotchas.

Ringkasan: backend = Google Apps Script (`script/Code.js`) di atas Google Sheets; klien = landing page (`index.html`/Vercel), portal admin (`script/index.html`), shell Capacitor (`www/`), dan app Flutter (`flutter/`). URL backend disimpan di `gas-endpoint.txt` — setelah deploy GAS baru jalankan `npm run sync:gas`.
