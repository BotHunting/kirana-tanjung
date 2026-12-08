# Spec — Sistem Informasi Manajemen Terpadu & Portal Publik

**Produk:** Natala Studio (brand publik) — anak perusahaan **CV. Kirana Tanjung Pelakar**, Gresik, Jawa Timur.
**Domain publik:** https://kirana-tanjung.vercel.app/ (landing `index.html` di root, di-host Vercel).

## Layanan Bisnis

| Modul | Sheet GAS | Deskripsi |
|---|---|---|
| IT & Web (Desain) | `IT` | Portofolio proyek web/sistem (nama, tag, link gambar, deskripsi, PIC, tipe order, status) |
| Percetakan | `Percetakan` | Pesanan cetak (banner, spanduk, kartu nama, dll.) |
| Boutique/Konveksi | `Boutique` | Produksi seragam & fashion custom |
| Fashion | `Fashion` | lini fashion terpisah dari Boutique |
| Biro Jasa | `Biro Jasa` | Pengurusan dokumen kendaraan (STNK, KIR, SAMSAT, REKOM) — data **di-mask** untuk publik |
| Surat (Layanan) | `Surat` | Layanan surat dengan tipe order: `quote`, `direct`, `preorder` |
| Orders | `Orders` | Order pelanggan lintas kategori (`logOrderToSheet`, `addOrderAdmin`, `updateOrderAdmin`, `updateOrderStatusAdmin`, `deleteOrderAdmin`) |
| Users | `Users` | Akun admin/staff; kolom: username, password(hash), ..., role (kolom ke-6, index 5) |
| Pengaturan | `Pengaturan` | Konfigurasi teks/tampilan website (key, label, value, group) — dikelola via `getSiteConfigMap`/`saveSiteConfig` |

## Roles & Permissions (RBAC)

Role disimpan di sheet `Users` kolom 6. Permission dicek **server-side** via `checkPermission()` (melempar error bila ditolak).

| Permission | admin | staff | user |
|---|---|---|---|
| canViewAnalytics | ✓ | ✓ | ✗ |
| canExportData | ✓ | ✓ | ✗ |
| canImportData | ✓ | ✗ | ✗ |
| canBroadcastWA | ✓ | ✓ | ✗ |
| canEditDesain / canEditPrint / canEditBoutique / canEditFashion / canEditJasa | ✓ | ✓ | ✗ |
| canDeleteData | ✓ | ✗ | ✗ |
| canManageUsers | ✓ | ✗ | ✗ |
| canManageOrders | ✓ | ✓ | ✗ |

Catatan: `Surat` memakai permission `canEditJasa` (sama dengan Biro Jasa).

## Fitur Utama

1. **Portal publik (marketplace)** — satu fetch `getMarketplaceData()`: katalog semua layanan + daftar PIC. Data sensitif tidak pernah dikirim; Biro Jasa di-mask server-side (`maskNama`, `maskPlat`).
2. **Admin panel** — login (username+password → `sessionToken` acak via `CacheService`, TTL 6 jam), kelola CRUD per sheet, export/import CSV (`importDataFromCSV`), broadcast WhatsApp, kelola teks website (sheet Pengaturan), kelola role user (`updateUserRole`, khusus admin). Semua aksi tulis/admin wajib `sessionToken` valid — `username` dari klien tidak lagi dipercaya.
3. **Surat kuasa & kwitansi** — template HTML `kuasa.html` & `kwitansi.html` di-render server-side (`getKuasaHtml`, `getKwitansiHtml`, `terbilang` untuk angka→huruf).
4. **WhatsApp broadcast** — kirim teks via Meta WhatsApp Business API; kredensial di **Script Properties**: `WA_ACCESS_TOKEN`, `WA_PHONE_NUMBER_ID`, `WA_API_VERSION` (default `v18.0`). Nomor dinormalisasi ke format `62xxx`.
5. **Aplikasi mobile Flutter** (`flutter/`) — app Android native (Capacitor juga tersedia via `www/`): katalog per layanan, dashboard, import/export CSV, broadcast WA, surat kuasa/kwitansi, cek update via GitHub Releases.
6. **Kontak WA resmi per kategori** — hardcode di `flutter/lib/config.dart` (`waDesainSistem`, `waPercetakan`, `waBoutique`, `waBiroJasa`).

## Integrasi & Endpoint

- **Backend tunggal:** Google Apps Script Web App (`/exec`), `executeAs: USER_DEPLOYING`, `access: ANYONE_ANONYMOUS`, timezone `Asia/Jakarta`, runtime V8. URL disimpan di `gas-endpoint.txt` (sumber kebenaran).
- **API JSON untuk Flutter** via query param `action`: `login`, `verifySession`, `getPublicPICs`, `getData`, `updateData`, `addData`, `deleteData` → `ContentService` JSON. Aksi tulis mengirim `sessionToken`; `getData` tanpa token mengembalikan data tersanitasi (tanpa `users`, Biro Jasa & orders di-mask).
- **Portal admin** via `google.script.run` (hanya jalan di dalam iframe GAS).
- **Sinkronisasi URL:** `npm run sync:gas` (`sync-gas-url.js`) menulis ulang URL `/exec` di `index.html`, `www/index.html`, `flutter/lib/config.dart`, lalu menyalin `gas-endpoint.txt` ke `www/`.

## Batasan & Catatan Penting

- Spreadsheet adalah satu-satunya database — tidak ada DB lain. Semua query via `SpreadsheetApp`.
- GAS punya kuota: eksekusi ~6 menit, `UrlFetchApp` terbatas per hari; `getAllDataForDashboard` menarik **semua** sheet sekaligus.
- Password di-hash SHA-256 **dengan salt** (`v2$` + SHA-256(username|AUTH_SECRET|password), secret di Script Properties `AUTH_SECRET`); format lama (plaintext / unsalted) tetap diverifikasi dan otomatis dimigrasi saat login berikutnya.
- Endpoint `/exec` bersifat publik (ANYONE_ANONYMOUS) — semua aksi wajib validasi permission server-side; jangan pernah percaya input klien.
- `HtmlService.XFrameOptionsMode.ALLOWALL` diset agar portal bisa di-iframe dari landing page.
- Klien web (`www/`, `index.html`) mem-fetch `gas-endpoint.txt` saat runtime untuk override URL iframe — file ini harus ikut ter-deploy.
