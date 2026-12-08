# Architecture — kirana-tanjung

## Gambaran Sistem

```
┌─────────────────┐   ┌──────────────────────┐   ┌─────────────────┐
│ Landing Page    │   │ Portal Admin + Publik│   │ Flutter App     │
│ index.html      │   │ script/index.html    │   │ flutter/lib/    │
│ (Vercel, SEO)   │   │ (HtmlService/GAS)    │   │ (Android APK)   │
└────────┬────────┘   └──────────┬───────────┘   └────────┬────────┘
         │ iframe /exec          │ google.script.run      │ HTTP ?action=
         │                       │                        │
         └───────────────────────┴───────────┬────────────┘
                                             ▼
                             ┌───────────────────────────────┐
                             │ Google Apps Script Web App    │
                             │ script/Code.js (router doGet) │
                             │ HtmlService + ContentService  │
                             └───────────────┬───────────────┘
                                             ▼
                             ┌───────────────────────────────┐
                             │ Google Sheets (satu-satunya   │
                             │ database)                     │
                             └───────────────────────────────┘
```

## Struktur File & Folder (path aktual)

### Root — landing page & tooling

| Path | Peran |
|---|---|
| `index.html` | Landing page publik "Natala Studio": meta SEO, loader, `<iframe>` ke GAS `/exec`, JSON-LD, `robots.txt`/`sitemap.xml` untuk Vercel. Fetch `gas-endpoint.txt` untuk override URL iframe saat runtime |
| `gas-endpoint.txt` | **Sumber kebenaran** URL `/exec` deployment GAS |
| `sync-gas-url.js` / `sync-gas-url.ps1` | `npm run sync:gas` — rewrite URL `/exec` di `index.html`, `www/index.html`, `flutter/lib/config.dart`, lalu copy endpoint ke `www/gas-endpoint.txt` |
| `package.json` + `package-lock.json` | Dependency `@capacitor/*` + script `sync:gas` (`node_modules/` hasil install, tidak di-track). `"main": "index.js"` tidak dipakai (tidak ada index.js) |
| `capacitor.config.json` | `appId: com.kiranatanjung.app`, `webDir: "www"` — untuk build Android Capacitor dari shell `www/` (folder `android/` hasil `cap add` di-ignore) |
| `www/` | Web assets statis: `index.html` (shell iframe untuk Capacitor, fetch `gas-endpoint.txt` saat runtime), `gas-endpoint.txt` (copy), `Kirana.png` (logo), `materai.png` (gambar materai) |
| `robots.txt`, `sitemap.xml` | SEO untuk landing page |
| `AGENTS.md` | Rules always-on untuk agen (wajib baca `docs/spec.md` + `docs/architecture.md` dulu) |
| `docs/` | `spec.md` (spesifikasi produk/roles/aturan bisnis) + `architecture.md` (file ini) |
| `PRD_Kirana_Tanjung.pdf`, `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `LICENSE` | Dokumentasi produk & repo |
| `.devin/` | `config.json` (requiredPlugins: `affaan-m/ECC`, `elementalsouls/Claude-BugHunter`, `thedotmack/claude-mem#plugin`) + `skills/` (`karpathy-guidelines`, `modern-web-guidance`, `project-web-guidance`, `scrapling-official`). claude-mem = memori persisten lintas sesi; datanya lokal per mesin — sinkronkan folder data claude-mem bila pindah PC |
| `.agents/rules/full-stack.md` | Rules format `.agents` |
| `.github/` | Issue templates + workflows (CodeQL, Jekyll-Docker, static — untuk GitHub Pages) |
| `.codebase-memory/` | Artefak memory tooling (bukan kode aplikasi) |
| `.env.example` | Template env (cek isinya bila perlu secret) |

### `script/` — backend Google Apps Script (project clasp)

| Path | Peran |
|---|---|
| `.clasp.json` | `scriptId` project GAS — `clasp push` dari folder ini |
| `appsscript.json` | Manifest: timezone `Asia/Jakarta`, V8, webapp `executeAs: USER_DEPLOYING`, `access: ANYONE_ANONYMOUS` |
| `Code.js` | Seluruh backend: router `doGet`, auth, RBAC, CRUD sheet, marketplace publik, orders, pengaturan, WA broadcast, render kuasa/kwitansi |
| `index.html` | **Portal admin + view publik** (satu file monolit ~240KB, Tailwind CDN, vanilla JS, `google.script.run`). Di-serve oleh `doGet` via `HtmlService.createTemplateFromFile('index')` |
| `dashboard.html` | Fragmen form admin — di-include ke `index.html` via `<?!= include('dashboard') ?>` (line ~498) |
| `kuasa.html` | Template Surat Kuasa — dirender server-side `getKuasaHtml()` via `HtmlService.createHtmlOutputFromFile('kuasa')` |
| `kwitansi.html` | Template Kwitansi — dirender `getKwitansiHtml()` dengan pola yang sama |
| `google534188cf26a92a25.html` | File verifikasi domain Google |
| `package.json` + `package-lock.json` | Dependency `@types/google-apps-script` untuk type-checking (`npm install` di folder ini) |
| `.vscode/settings.json` | Setting editor folder ini |

### `flutter/` — aplikasi Android native

| Path | Peran |
|---|---|
| `lib/main.dart` | Entry point; batasi image cache (10MB) untuk HP kentang; routing antar layar |
| `lib/config.dart` | `databaseUrl` (endpoint GAS), `updateApiUrl` (GitHub Releases), nomor WA per kategori, URL logo/materai, signature & stamp base64, `formatCurrency()` |
| `lib/design.dart`, `percetakan.dart`, `boutique.dart`, `konveksi.dart`, `jasa.dart`, `kuasa.dart` | Satu file per modul layanan (mapping ke sheet: IT, Percetakan, Boutique, Fashion, Biro Jasa, Surat) |
| `lib/dashboard.dart`, `lib/analytics.dart` | Dashboard admin & statistik |
| `lib/csv_import.dart`, `lib/csv_export.dart` | Import/export CSV per sheet |
| `lib/wa_broadcast.dart` | Broadcast WhatsApp dari app |
| `pubspec.yaml` / `pubspec.lock` | Dependencies Flutter (http, google_fonts, cached_network_image, url_launcher, package_info_plus, flutter_native_splash, flutter_markdown, dll.) |
| `fonts/MaterialIcons-Regular.otf` | Font ikon |
| `build_apks.ps1` / `build_apks.sh` | Script build APK release |
| `android/` | Project Android (sebagian file ter-track; `local.properties` sudah di-untrack — berisi path lokal) |
| `web/`, `windows/` | Platform build Flutter lokal (tidak ter-track di git) |
| `.metadata`, `analysis_options.yaml`, `.gitignore`, `README.md`, `.vscode/` | Konfigurasi project Flutter |

## Backend GAS (`script/Code.js`)

Router `doGet(e)`:

- `?action=login|getData|updateData|addData|deleteData` → `ContentService` JSON (dipakai Flutter).
- Tanpa `action` → `HtmlService.createTemplateFromFile('index')` → portal admin, `XFrameOptionsMode.ALLOWALL` agar bisa di-iframe dari landing page.

Lapisan utama:

- **Auth:** `checkLogin` (verifikasi `verifyUserPassword` — plaintext/unsalted lama + `v2$` bersalt, rate-limit `CacheService`: kunci `lock_<user>` & `attempts_<user>`), `createUserSession`/`verifySessionToken`/`requireSession` (token `session_<uuid>` di CacheService, TTL 6 jam), `getUserRole` (kolom ke-6 sheet Users), `hasPermission`, `checkPermission`. Semua fungsi tulis menerima `sessionToken`, bukan username mentah.
- **Data:** `getSheetData` (header → key snake_case, format tanggal via `Session.getScriptTimeZone()`), `addDataToSheet`, `updateDataInSheet`, `deleteDataFromSheet` — semua menulis `timestamp` & `username` petugas dari session token.
- **Publik:** `getMarketplaceData` (single fetch), `getPublicPICList`/`getPublicPics` (PIC is_pic==TRUE: pic_id, nama, divisi, no_wa, tipe_transaksi), masking `maskNama`/`maskPlat`/`maskPhone` untuk Biro Jasa & orders publik.
- **Order:** `addOrderAdmin`, `updateOrderAdmin`, `updateOrderStatusAdmin`, `deleteOrderAdmin`, `logOrderToSheet`.
- **Pengaturan:** sheet `Pengaturan` (key/label/value/group) via `ensurePengaturanSheet`, `getSiteConfigMap`, `saveSiteConfig`.
- **Eksternal:** `sendWABroadcast` → Meta WhatsApp Business API (`UrlFetchApp`), kredensial dari `PropertiesService.getScriptProperties()` (`WA_ACCESS_TOKEN`, `WA_PHONE_NUMBER_ID`, `WA_API_VERSION`).
- **Util:** `terbilang`, `escapeHtml`, `hargaFinal`/`diskonPct`/`parseNum`, `setOptionalUrlCols`, `canonicalSheetName`, `getKuasaHtml`/`getKwitansiHtml`, `importDataFromCSV`, `updateUserRole`, `include`.

## Pola Integrasi Klien

- **Portal admin & publik** berbagi `script/index.html` yang sama; view publik vs admin dibedakan di client berdasarkan login (`google.script.run`).
- **Flutter** memakai endpoint JSON `getData` (satu kali ambil semua data) + deep-link WA (`AppConfig.getWaUrl`). Login menghasilkan `sessionToken` yang disimpan di state dan dikirim pada `getData`/`updateData`/`addData`/`deleteData`; tanpa token, `getData` mengembalikan data tersanitasi. Tidak ada session permanen — token hidup 6 jam di CacheService.
- **URL GAS bisa berubah** setiap deploy baru → edit `gas-endpoint.txt` lalu `npm run sync:gas` (atau `sync-gas-url.ps1` di PowerShell).
- **Dua jalur Android:** (1) app Flutter native di `flutter/`; (2) shell Capacitor `www/` via `capacitor.config.json`. Keduanya menampilkan UI yang sama (iframe/JSON ke GAS yang sama).

## Deploy & Tooling

- **GAS:** edit `script/`, `clasp push` dari `script/` (`.clasp.json`), deploy web app baru → copy URL `/exec` ke `gas-endpoint.txt` → `npm run sync:gas` → commit.
- **Web:** push ke GitHub → Vercel auto-deploy root `index.html` + aset statis.
- **Android (Flutter):** `cd flutter && flutter pub get && flutter build apk` (lihat `build_apks.ps1`/`.sh`); update check membaca GitHub Releases API (`AppConfig.updateApiUrl`).
- **Android (Capacitor):** `npx cap add android` / `npx cap sync` lalu build Android Studio.
- **Dependensi root:** hanya `@capacitor/*`. `script/package.json` hanya untuk types (`@types/google-apps-script`). Tidak ada test framework.

## Catatan untuk Agen

- **Jangan edit file hasil generate:** `flutter/android/.../GeneratedPluginRegistrant.java`, `flutter/android/local.properties` (sudah di-untrack — path lokal per komputer), `flutter/.dart_tool/`, `flutter/pubspec.lock` manual.
- **`script/index.html` adalah monolit** — cari fungsi JS dengan grep nama fungsi (`handleForm`, `openEditModal`, `filterAdminTable`, `showDashboardView`, dll.), jangan baca seluruh file.
- **Semua tulisan ke sheet wajib lewat fungsi di `Code.js`** yang sudah ada — pertahankan pola permission-check + timestamp + username.
- **Nama sheet harus sinkron** antara `Code.js` (`canonicalSheetName`), `script/index.html` (mapping `sheetName` ~line 1550), dan `flutter/lib/*.dart`.
- **`gas-endpoint.txt` adalah satu-satunya sumber URL `/exec`** — jangan hardcode URL baru di tempat lain; selalu lewat `sync-gas-url`.
- Verifikasi manual: `clasp push` + deploy GAS untuk backend; `flutter analyze` untuk app; tidak ada automated test.
