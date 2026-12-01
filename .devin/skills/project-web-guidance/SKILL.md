---
name: project-web-guidance
description: Modern web development guidance for this Google Apps Script project (index.html, dashboard.html, kwitansi.html). Use when writing or reviewing HTML/CSS/JS UI code — covers responsive design, dark mode, accessibility, performance, and Apps Script constraints.
license: MIT
---

# Modern Web Guidance

Panduan modern web untuk project ini: single-page app vanilla JS + Tailwind CDN di Google Apps Script (`script/index.html`, `script/dashboard.html` di-include via `<?!= include('dashboard') ?>`, `script/kwitansi.html` untuk cetak via iframe `srcdoc`).

## 1. Responsive & Mobile-First

- Gunakan breakpoint Tailwind (`sm:`, `md:`, `lg:`) — mobile first, desktop sebagai enhancement.
- Satu elemen input per fungsi: jangan duplikasi search/filter input untuk mobile & desktop tanpa sinkronisasi `value` (lihat fix search bar ganda).
- Tabel admin wajib `overflow-x-auto` wrapper + `whitespace-nowrap` pada kolom aksi; batasi teks panjang dengan `line-clamp-2/3` + `title` tooltip.
- Modal: `max-h-[90vh] overflow-hidden`, area scroll hanya di body modal, tombol aksi `shrink-0` agar selalu terlihat.

## 2. Dark Mode (`class` strategy)

- Toggle menulis class `dark` di `<html>`; `tailwind.config = { darkMode: 'class' }`.
- Setiap komponen baru WAJIB punya pasangan `dark:` untuk bg, text, border — jangan andalkan warna default.
- Untuk section yang di-include (`dashboard.html`), override via `<style>` `.dark .admin-form ...` karena class `dark:` inline tetap berlaku, tapi CSS kustom butuh selector `.dark` manual.
- Cek kontras: teks terang (`#f1f5f9`–`#e2e8f0`) di atas `#0f172a`/`#1e293b`; hindari `text-slate-600` polos tanpa `dark:` pair.

## 3. Forms & Input

- Input wajib `label` (bahkan `text-[10px] uppercase`) — jangan placeholder-only.
- `type="url"` untuk link, `type="number" min/max` untuk angka/persentase, `required` pada field wajib.
- Nilai yang harus tetap case-sensitive (URL, `pic_id`, `varian`, `ikon`) jangan dilewatkan `toUpperCase()` — lihat exclusion list di `submitEdit`.
- Multi-select (mis. varian ukuran) pakai hidden input + tombol toggle yang menulis string comma-separated — tetap kompatibel dengan `FormData`.

## 4. Performance

- Gambar: `loading="lazy"`, `object-contain` untuk detail produk (jangan crop), thumbnail `w-12 h-12 object-cover` + `onerror` fallback ikon.
- Hindari render ulang seluruh DOM: update via `innerHTML` string builder sudah dipakai — pertahankan pola itu, jangan tambah framework.
- `escapeHTML()`/`esc()` wajib untuk SEMUA data sheet yang masuk HTML (mencegah XSS & rusak markup).

## 5. Apps Script Constraints

- Tidak ada Node/npm runtime di GAS — vanilla JS ES6+ saja, tanpa build step.
- `google.script.run` async: selalu `withSuccessHandler`/`withFailureHandler`; tampilkan loading state selama request.
- File cetak (`kwitansi.html`, `kuasa.html`) di-render via `HtmlService.createHtmlOutputFromFile` + injeksi regex-safe; cetak via iframe `srcdoc` + `contentWindow.print()` dengan guard anti double-print.
- Kolom sheet baru harus ditulis by header name (lihat `setOptionalUrlCols`) — jangan hardcode index kolom, sheet Flutter lama harus tetap kompatibel.

## 6. UX Consistency

- Tombol aksi ikon sejajar: `flex items-center justify-center gap-1.5`, `title` tooltip wajib.
- Badge status: satu helper (`statusBadge`, `adminPriceCell`) — jangan duplikasi logika warna.
- Toast/alert untuk feedback; `confirm()` untuk aksi destruktif (hapus).
- Empty state tiap tabel: `<tr><td colspan=N>Tidak ada data...</td></tr>`.
