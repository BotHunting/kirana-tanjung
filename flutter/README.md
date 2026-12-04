# Natala Studio

## Natala Studio Management Dashboard (by Kirana Tanjung)

Aplikasi Flutter teroptimasi untuk manajemen data dan layanan Natala Studio (anak perusahaan CV. Kirana Tanjung Pelakar).

---

### Versi Aplikasi: `1.2.3`

### Fitur Utama:

-   **Auto Update & Popup Notification**:
    -   Mekanisme deteksi versi otomatis dari GitHub Releases (`BotHunting/kirana-tanjung`).
    -   Notifikasi pop-up interaktif untuk pembaruan aplikasi (APK & PWA).
    -   Pengunduhan APK in-app dan *force refresh* Service Worker untuk PWA.
-   **Optimasi Performa**:
    -   Pembatasan cache gambar (`cached_network_image`) untuk mengurangi penggunaan memori.
    -   Offloading parsing JSON ke *isolate* (`compute`) untuk mencegah *UI jank*.
-   **Konsistensi UI/UX**:
    -   Penggunaan `web/favicon.png` sebagai ikon aplikasi di seluruh platform (Android, iOS, Web) dan komponen UI.
    -   Penyelarasan API warna (`withValues` vs `withOpacity`) untuk kompatibilitas SDK Flutter terbaru.
-   **Manajemen Data**:
    -   Integrasi dengan Google Sheets sebagai backend data (melalui Google Apps Script).
    -   Fungsionalitas CRUD (Create, Read, Update, Delete) untuk data desain, percetakan, dan biro jasa.
    -   Fitur pencarian dan filter data yang responsif.
-   **Cetak Dokumen**:
    -   Generasi dan pratinjau PDF Surat Kuasa untuk layanan biro jasa.
    -   Fungsionalitas cetak langsung melalui `printing` package.

---

### Catatan Perubahan (v1.2.3):
- **Perapihan UI Tab Dashboard**: `ClipRRect` + `dividerHeight: 0` + padding & label style konsisten pada TabBar admin; label `Order & Transaksi` disingkat menjadi `Order`.

### Catatan Perubahan (v1.2.2):
- **Update Dependensi Maksimal**: Seluruh paket direct & transitive dinaikkan ke versi terbaru (`flutter pub outdated`: no outdated packages).
- **Package Baru**: `qr` 4.0.1, `cross_file` 0.4.0, `csv` 8.0.0, `fl_chart` 1.3.2, `cached_network_image` 4.1.1, `flutter_markdown_plus` 1.0.12 (pengganti `flutter_markdown` yang discontinued), `material_ui` 1.12.0, `google_fonts` 9.0.0.
- **Patch Pub Cache**: Penyesuaian API `QrCode` (qr 4.x) pada `barcode` dan API `XFile` abstract class (cross_file 0.4.0) pada plugin `file_picker` — diperlukan hingga plugin induk resmi mendukung versi baru.
- **Tidak ada perubahan kode aplikasi** (`flutter/lib/`) — seluruh update kompatibel tanpa breaking change di sisi aplikasi.

### Catatan Perubahan (v1.2.1):
- **Migrasi Toolchain Android**: Upgrade ke JDK 27, Gradle 9.9.3, AGP 9.3.1, dan Built-in Kotlin AGP 9.
- **Update Dependensi**: `file_picker` 8.3.7 → 13.4.1 dan `package_info_plus` 8.3.1 → 10.2.2 (kepatuhan compileSdk 36).
- **Perbaikan Status Katalog**: Normalisasi status stok `Tersedia`/`Habis` yang benar untuk item Konveksi & Boutique.
- **Migrasi API file_picker**: Penyesuaian `csv_import.dart` ke API `FilePicker.pickFiles()` dan `readAsBytes()`.

### Catatan Perubahan (v1.1.3):
- **Masking Data Sensitif (Security)**: Implementasi fungsi `_maskData` untuk menyembunyikan identitas pemilik, nomor uji, dan masa aktif saat pengguna belum login (format: `prefix***suffix` dengan 1 karakter awal & akhir terlihat).
- **Validasi Login pada Aksi Kritis**: Tombol cetak Surat Kuasa memvalidasi status login sebelum eksekusi, menampilkan snackbar jika pengguna belum login.
- **Perbaikan Bug Navigasi (Index Overflow)**: Implementasi clamp pada `selectedIndex` untuk mencegah error "index out of bounds" saat role berganti (user hanya 2 tab, admin/staff 6 tab).
- **Perbaikan Routing Role-based**: Penyesuaian mapping index navigasi untuk role user (index 1 → Biro Jasa) dan admin/staff (index 5 → Dashboard).
- **Optimasi Performa Biro Jasa**:
  - Ekstraksi logika filter/sort ke method terpisah `_filterAndSortItems()` untuk menghindari perhitungan berulang.
  - Penambahan `RepaintBoundary` pada ListView untuk mengisolasi repaint dan mengurangi jank.
  - Modularisasi widget kartu ke `_buildItemCard()` untuk optimasi rebuild individual.
- **Perbaikan UI Dashboard**:
  - Restrukturisasi header salam dengan `Expanded` dan `maxLines: 1` + `overflow: ellipsis` untuk mencegah badge role overflow.
  - Implementasi `FittedBox` pada label StatTile untuk mencegah text truncation pada kartu statistik.
- **Pembersihan Kode**: Penghapusan class `_WelcomeBanner` yang tidak digunakan dan parameter `userName` yang redundant dari `_HomePage`.

### Catatan Perubahan (v1.1.2):
- **Re-Branding Natala Studio (by Kirana Tanjung)**: Penyelarasan identitas visual dan operasional anak perusahaan pada antarmuka utama, app bar, header, dan template notifikasi WhatsApp pengingat jatuh tempo KIR/SAMSAT. Legalitas korporat tetap terikat pada CV. Kirana Tanjung Pelakar.
- **Refaktor Root Widget & Multiplatform Title**: Pembaruan kelas aplikasi menjadi `NatalaStudioApp`, konfigurasi `android:label` pada `AndroidManifest.xml`, metadata `web/manifest.json`, `<title>` di `web/index.html`, serta judul jendela desktop di `windows/runner/main.cpp`.
- **Otomasi Penamaan Build Biner**: Sinkronisasi skrip kompilasi `build_apks.sh` dan `build_apks.ps1` untuk mengekspor artefak APK dengan prefix `Natala-Studio-Kentang`, `Natala-Studio-Medium`, dan `Natala-Studio-Super-Universal`.
- **Pembersihan Encoding Ganda (Bugfix)**: Menghapus `Uri.encodeComponent` redundan pada pemanggilan WhatsApp di `dashboard.dart` demi kestabilan pesan pada runtime web/browser.
- **Audit Target SDK (2026)**: Peningkatan build Android ke target API level 36 (Android 16) demi kepatuhan regulasi Google Play Store terbaru tahun 2026.
- **Penyempurnaan Helper**: Optimalisasi parser format Rupiah dinamis serta pemetaan nama bulan lokal terpusat di `AppConfig`.
- **Integrasi PWA & Web**: Sinkronisasi asset `web/favicon.png` sebagai ikon global aplikasi.

### Catatan Perubahan (v1.1.1):
- **Mekanisme Secret Login**: Menghilangkan tombol login visual, beralih ke pemicu 3x klik logo untuk membuka gerbang login.
- **Katalog Boutique & Konveksi**: Implementasi reaktivitas state dan UI list dinamis bebas crash menggunakan batasan tinggi gambar absolut (180px).
- **Fix UI Overflow**: Restrukturisasi tombol CRUD admin menjadi Grid 2x2, serta penyesuaian rasio aspek StatTile Dashboard beranda.
- **Format Rupiah Dinamis**: Helper mata uang pintar terpusat di `AppConfig` untuk standardisasi format nominal data numerik dari Google Sheets.
- **Refaktor & Clean Code**: Penghapusan total file redundant `lib/item.dart` dan penggabungan logika form penyeleksi status/kategori ke dalam `lib/dashboard.dart`.

---

### Panduan Teknis & Build:

-   **Optimasi Dependensi**:
    -   Pembersihan dependensi tidak terpakai (`webview_flutter`, `web`) untuk reduksi ukuran biner.
    -   Otomatisasi pembersihan impor menggunakan `dart fix --apply`.
-   **Konfigurasi Build Android**:
    -   **SDK Version**: `minSdkVersion 21`, `targetSdkVersion 36`, `compileSdkVersion 36` (Kepatuhan Google Play 2026).
    -   **Toolchain Fix**: Penghapusan *hardcoded* `ndkVersion` untuk fleksibilitas compiler.
    -   **JDK Compatibility**: Menggunakan JDK 27 (`C:/Android/jdk-27.0.1.1`) dengan Gradle 9.9.3+.
-   **Export Produksi**:
    ```bash
    # Membersihkan cache korup
    flutter clean
    
    # Build APK terpisah per arsitektur (ARMv7, ARMv8, x86_64)
    flutter build apk --release --split-per-abi
    ```
-   **Keamanan & Ukuran**:
    -   Implementasi R8/ProGuard (`minifyEnabled true`) untuk *code shrinking* dan *obfuscation*.

---
