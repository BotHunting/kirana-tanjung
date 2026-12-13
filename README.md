# CV. Kirana Tanjung Pelakar / Natala Studio - Web Application

Aplikasi web berbasis Google Apps Script untuk manajemen layanan bisnis: Desain, Percetakan, Boutique, dan Biro Jasa.

## 📋 Table of Contents

- [Fitur Utama](#fitur-utama)
- [Phase 1 Features](#phase-1-features)
- [Role Management System](#role-management-system)
- [Struktur Sheet](#struktur-sheet)
- [Setup WhatsApp Business API](#setup-whatsapp-business-api)
- [Deployment](#deployment)
- [Troubleshooting](#troubleshooting)

---

## 🚀 Getting Started

### Prerequisites

Sebelum memulai, pastikan Anda memiliki:
- Akun Google (Gmail)
- Akses ke Google Sheets
- Meta Business Account (untuk WhatsApp Business API)
- Node.js dan npm terinstall (untuk deployment)

### Langkah 1: Setup Google Sheet

1. **Buat Google Sheet baru**
   - Buka [Google Sheets](https://sheets.google.com)
   - Buat sheet baru dengan nama "Kirana Tanjung Database"

2. **Buat Sheet Tabs**
   Buat sheet tabs berikut dengan struktur yang sesuai:
   - `Users` - Data user dan role
   - `Desain` - Data layanan desain (alias: `IT`)
   - `Percetakan` - Data produk percetakan
   - `Boutique` - Data produk boutique
   - `Fashion` - Data produk fashion
   - `Biro Jasa` - Data layanan biro jasa (STNK, tracking berkas klien)
   - `Surat` - Katalog layanan biro jasa (Layanan Surat & Administrasi Kendaraan)
   - `Orders` - Data order/transaksi pelanggan
   - `Pengaturan` - CMS teks & tampilan website (kolom: `key`, `label`, `value`, `group`)

3. **Setup Header Sheet Users**
   - Baris 1 (Header): Username, Password, Nama, NIK, Alamat, Role
   - Tambahkan minimal 1 user admin:
     - Username: `admin`
     - Password: `password_anda` (akan dihash di backend)
     - Nama: `Administrator`
     - Role: `admin`

4. **Setup Header Sheet Biro Jasa**
   - Baris 1 (Header): Timestamp, Layanan, Nama, Merek, Type, No. Kendaraan, Deskripsi, Progres, WhatsApp, Masa Aktif, STNK, Username

5. **Setup Header Sheet Desain**
   - Baris 1 (Header): Timestamp, Project, Deskripsi, Link Gambar, Tag, WhatsApp, Status

6. **Setup Header Sheet Percetakan**
   - Baris 1 (Header): Timestamp, Produk, Harga, Ikon, WhatsApp, Status, Keterangan, Min. Order

7. **Setup Header Sheet Boutique**
   - Baris 1 (Header): Judul, Kategori, Deskripsi, Harga, Min. Order, Gambar URL, Status

### Langkah 2: Setup Google Apps Script Project

1. **Install Clasp CLI**
   ```bash
   npm install -g @google/clasp
   ```

2. **Login ke Google**
   ```bash
   clasp login
   ```
   - Browser akan terbuka
   - Login dengan akun Google Anda
   - Berikan izin akses

3. **Clone Project dari GitHub**
   ```bash
   git clone https://github.com/username/kirana-tanjung.git
   cd kirana-tanjung/script
   ```

4. **Setup Clasp Project**
   ```bash
   clasp create --title "Kirana Tanjung Web App" --type webapp
   ```
   - Pilih project type: "Web app"
   - Copy Script ID yang dihasilkan

5. **Update appsscript.json**
   Buka file `appsscript.json` dan update:
   ```json
   {
     "timeZone": "Asia/Jakarta",
     "exceptionLogging": "STACKDRIVER",
     "runtimeVersion": "V8",
     "webapp": {
       "executeAs": "USER_ACCESSING",
       "access": "DOMAIN"
     }
   }
   ```

### Langkah 3: Konfigurasi Google Sheet ID

1. **Dapatkan Sheet ID**
   - Buka Google Sheet yang Anda buat di Langkah 1
   - Sheet ID ada di URL: `https://docs.google.com/spreadsheets/d/SHEET_ID/edit`
   - Copy bagian `SHEET_ID`

2. **Update Code.js**
   Buka file `Code.js` dan update baris 1:
   ```javascript
   const SHEET_ID = 'YOUR_SHEET_ID_HERE'; // Ganti dengan Sheet ID Anda
   ```

### Langkah 4: Setup WhatsApp Business API (Opsional)

Jika ingin menggunakan fitur WhatsApp Broadcast:

1. Ikuti panduan lengkap di [Setup WhatsApp Business API](#setup-whatsapp-business-api)
2. Isi Script Properties di Apps Script (`Project Settings → Script Properties`):
   - `WA_ACCESS_TOKEN` — access token WhatsApp Business API
   - `WA_PHONE_NUMBER_ID` — Phone Number ID pengirim
   - `WA_API_VERSION` — opsional (default `v18.0`)

### Langkah 5: Deploy Aplikasi

1. **Push Code ke Google Apps Script**
   ```bash
   npx clasp push
   ```

2. **Deploy sebagai Web App**
   ```bash
   npx clasp deploy
   ```

3. **Salin Deployment URL**
   - Copy URL web app yang dihasilkan
   - URL format: `https://script.google.com/macros/s/DEPLOYMENT_ID/exec`

### Langkah 6: Penggunaan Pertama

1. **Buka Aplikasi**
   - Buka deployment URL di browser
   - Klik logo 3x untuk membuka modal login

2. **Login sebagai Admin**
   - Username: `admin`
   - Password: `password_anda` (sesuai yang Anda set di sheet Users)

3. **Setup User Lain**
   - Setelah login, masuk ke tab "Users"
   - Tambahkan user baru dengan role:
     - `admin` - Akses penuh
     - `staff` - Akses terbatas (tidak bisa import/manage users)
     - `user` - Hanya view data sendiri di tab Biro Jasa

4. **Tambahkan Data**
   - Gunakan tab masing-masing layanan untuk menambahkan data
   - Atau gunakan fitur Import CSV untuk bulk import

### Quick Reference

| Task | Command |
|------|---------|
| Login Clasp | `clasp login` |
| Push Code | `npx clasp push` |
| Deploy | `npx clasp deploy` |
| Pull Code | `npx clasp pull` |
| Open Script Editor | `npx clasp open` |
| List Deployments | `npx clasp deployments` |

### Tips

- **Backup Data**: Selalu backup Google Sheet sebelum melakukan import data
- **Role Management**: Pastikan role di sheet Users diisi dengan benar (lowercase)
- **Username Consistency**: Kolom Username di sheet Biro Jasa harus sama dengan kolom Username di sheet Users
- **WhatsApp Test**: Tambahkan nomor Anda sebagai test number sebelum broadcast massal
- **Version Control**: Gunakan git untuk tracking perubahan code

---

## 🎯 Fitur Utama

### Fitur yang Sudah Ada
- ✅ Dark/Light mode toggle
- ✅ Responsive design dengan mobile menu
- ✅ Portfolio showcase 4 layanan (Web, Percetakan, Boutique, Biro Jasa)
- ✅ Tabel status project dan katalog produk
- ✅ Login sistem dengan authentication
- ✅ Dashboard admin untuk CRUD data
- ✅ Search/filter real-time
- ✅ Modal edit, preview produk, STNK, Surat Kuasa, **Kwitansi Pembayaran**
- ✅ WhatsApp integration per layanan (termasuk `wa_url` khusus per item)
- ✅ Shopee link per item (`shopee_url`)
- ✅ **Diskon % otomatis** (`harga_final` dihitung backend)
- ✅ Katalog **Surat/Layanan Biro Jasa** dinamis dari sheet `Surat`
- ✅ Tata kelola **Orders** (tambah/edit/hapus, status inline, cetak kwitansi)
- ✅ Auto-scroll katalog produk
- ✅ Data obfuscation untuk privacy
- ✅ Auto-refresh dashboard (5 menit)
- ✅ Secret login trigger (3x klik logo)

---

## 📱 Aplikasi Flutter — Update Terbaru

Semua perubahan berikut hanya di dalam `flutter/` (tidak mengubah `script/Code.js` atau file web):

### Navigasi & Dashboard
- **Dashboard dipindah ke AppBar** — `BottomNavigationBar` kini hanya 6 tab katalog: `Beranda`, `IT & Web`, `Percetakan`, `Konveksi`, `Fashion`, `Biro Jasa`. Role `user` tetap hanya melihat `Beranda` + `Biro Jasa`.
- **Tombol Dashboard** (`FilledButton` di AppBar) untuk admin/staff; tombol **Lacak Berkas** (jika `show_tracking_section` aktif) mengarah ke tab Biro Jasa — sudah role-aware (user → index nav yang benar).
- **Dashboard ringkas**: 6 tombol `+ Tambah` diganti satu tombol **`+ Tambah`** yang membuka bottom sheet pemilih divisi; aksi cepat **WA Broadcast** & **Refresh** berupa ikon ringkas.
- **KPI strip kompak**: `Orders`, `Omzet` (format `Rp Xjt`/`Rp Xrb`), `Selesai`, `Katalog` dalam satu baris.
- **TabBar horizontal scroll** dengan `tabAlignment: start` — label tidak terpotong; panel filter Order dipadatkan (search selalu terlihat, stat chips scroll horizontal).

### Beranda Gaya Marketplace
- Search bar ringkas, **hero promo compact** (dari `siteConfig`/`Pengaturan`), strip statistik pill, **category chips** (`Semua`, `IT & Web`, `Percetakan`, `Konveksi`, `Fashion`, `Surat & Biro Jasa`) + sort chips (`Terbaru`, `Termurah`, `Termahal`, `Diskon`).
- **Grid 2 kolom**: thumbnail seragam + badge diskon `-n%` & status `Tersedia`/`Habis` di sudut gambar, judul 2 baris, harga coret + harga final, chip varian/estimasi, aksi Shopee/WA.
- **Bottom sheet detail produk**: tap kartu membuka detail (gambar, harga, varian, deskripsi, meta) + tombol Shopee/WA + "Buka di {divisi}".

### Tata Kelola Order & Transaksi (tab dashboard)
- Filter status (`SEMUA/BARU/DIPROSES/SELESAI/DIBATALKAN`), filter divisi, pencarian (Order ID/nama/WA/produk).
- **Kartu order kompak** dengan **status stepper** `BARU → DIPROSES → SELESAI`, info pemesan/PIC/produk/total, aksi: ubah status, edit, hapus (konfirmasi), chat WA, kwitansi.
- **Kwitansi PDF lokal** via `package:pdf` + `printing` (`Printing.sharePdf`) — layout A4 lengkap, offline-friendly; plus kirim rekap via WA.
- Status stepper serupa untuk **tracking berkas Biro Jasa** (`Diterima → Diproses → Selesai`, hanya untuk user login).

### Sinkronisasi Backend (`Pengaturan` → `siteConfig`)
- `config.dart` membaca sheet `Pengaturan`: branding, hero/promo, judul+deskripsi tiap divisi, `show_tracking_section`, nomor WA per divisi — dengan fallback aman.
- Field katalog baru didukung di parsing & form admin: `harga`, `diskon` (%), `harga_final`, `shopee_url`, `wa_url`, `varian` (chip multi-select ukuran), `pic_id`, `tipe_order`, `stok`; status ternormalisasi `Tersedia`/`Habis`.
- Tab katalog **Surat** & **Fashion** tampil di beranda, jasa, dan dashboard admin.

### ⚠️ Keterbatasan yang Diketahui
- **Order write dari Flutter belum berfungsi penuh**: `doGet` di `Code.js` hanya mengekspos `updateData`/`addData`/`deleteData` generik yang tidak mendukung sheet `Orders` (fungsi `addOrderAdmin`/`updateOrderStatusAdmin`/dll sudah ada tapi hanya via `google.script.run` web). `deleteData('Orders')` berfungsi. Perlu endpoint HTTP baru di backend.
- `flutter analyze` belum dijalankan di mesin development (Flutter SDK tidak terinstall).

---

## 🚀 Phase 1 Features

### 1. Analytics Dashboard
- **Summary Cards**: Menampilkan total data per kategori (Desain, Percetakan, Boutique, Biro Jasa)
- **Status Distribution Chart**: Doughnut chart untuk distribusi status (Selesai, On Process, Aktif, Ditolak)
- **Revenue Estimation Chart**: Bar chart untuk estimasi revenue dari Percetakan dan Boutique
- **STNK Expiry Timeline Chart**: Bar chart untuk timeline masa aktif STNK (Expired, H-7, H-30, 30+ Hari, No Date)
- **Monthly Activity Chart**: Line chart untuk aktivitas bulanan
- **Refresh Button**: Untuk reload data analytics secara manual

### 2. Export Data
- Tombol **Export CSV** di setiap tab kategori
- Export otomatis dengan timestamp di nama file
- Format CSV yang sesuai dengan struktur data
- Validasi data sebelum export
- Password disembunyikan dengan `***` di export

### 3. Import Data
- Tombol **Import CSV** dengan modal upload
- Validasi file CSV (maksimal 5MB)
- Validasi header untuk memastikan format benar
- Parsing CSV yang robust (handle quotes, commas, newlines)
- Preview dan konfirmasi sebelum import
- Append data ke sheet yang sesuai
- **Only Admin**: Hanya role admin yang bisa import data

### 4. WA Broadcast Notification
- Tombol **Broadcast WA** untuk kirim pengingat massal
- Filter berdasarkan masa aktif STNK:
  - Expired (H-0)
  - H-7 (Kritis)
  - H-30 (Warning)
  - Tanpa Tanggal
- Preview penerima dengan kategori warna
- Template pesan dengan variabel dinamis:
  - `{nama}`, `{no_kendaraan}`, `{merek}`, `{type}`, `{layanan}`, `{masa_aktif}`
- Rate limit: maksimal 50 pesan per batch
- Konfirmasi sebelum kirim
- **Admin & Staff**: Role admin dan staff yang bisa broadcast

---

## 👥 Role Management System

### Role yang Tersedia

| Role | Analytics | Export | Import | Broadcast | Edit Data | Delete Data | Manage Users | View All Data |
|------|-----------|--------|--------|-----------|-----------|-------------|--------------|---------------|
| **Admin** | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Staff** | ✅ | ✅ | ❌ | ✅ | ✅ | ❌ | ❌ | ✅ |
| **User** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ (hanya data sendiri) |

### Permissions Detail

#### Admin
- View Analytics Dashboard
- Export Data (semua kategori)
- Import Data (CSV)
- Broadcast WA
- Edit semua kategori (Desain, Percetakan, Boutique, Biro Jasa)
- Delete data
- Manage Users (ubah role user lain)
- View semua data (tidak difilter)

#### Staff
- View Analytics Dashboard
- Export Data (semua kategori)
- Import Data (tidak diizinkan)
- Broadcast WA
- Edit semua kategori
- Delete data (tidak diizinkan)
- Manage Users (tidak diizinkan)
- View semua data (tidak difilter)

#### User
- View Analytics Dashboard (tidak diizinkan)
- Export Data (tidak diizinkan)
- Import Data (tidak diizinkan)
- Broadcast WA (tidak diizinkan)
- Edit data (tidak diizinkan - read-only)
- Delete data (tidak diizinkan)
- Manage Users (tidak diizinkan)
- **Hanya view Biro Jasa tab**
- **Hanya view data sendiri** (difilter berdasarkan kolom Username di sheet Biro Jasa)

### UI Features

#### Role Badge
- Badge role muncul di samping nama user setelah login
- Warna badge:
  - **Admin**: Merah (`bg-red-100 text-red-700`)
  - **Staff**: Biru (`bg-blue-100 text-blue-700`)
  - **User**: Abu-abu (`bg-slate-100 text-slate-700`)

#### Tab Visibility
- **User**: Hanya tab **Biro Jasa** yang terlihat, tab lain disembunyikan
- **Admin & Staff**: Semua tab terlihat (Desain, Percetakan, Boutique, Biro Jasa, Users)
- **Auto-switch**: User otomatis diarahkan ke tab Biro Jasa setelah login

#### Users Tab (Admin Only)
- Tab "Users" hanya muncul untuk admin
- Tampilkan semua user dengan info lengkap
- Dropdown untuk mengubah role secara langsung
- Konfirmasi sebelum mengubah role
- Admin tidak bisa mengubah role sendiri

---

## 📊 Struktur Sheet

### Sheet Users

**Kolom:**
| A | B | C | D | E | F |
|---|---|---|---|---|---|
| **Username** | Password | Nama | NIK | Alamat | **Role** |

**Contoh Data:**
```
Username | Password | Nama           | NIK | Alamat           | Role
admin    | ***      | Administrator  | ... | ...              | admin
staff1   | ***      | Staff One      | ... | ...              | staff
staff2   | ***      | Staff Staff    | ... | ...              | staff
budi     | ***      | Budi Santoso   | ... | ...              | user
andi     | ***      | Andi Wijaya    | ... | ...              | user
```

**PENTING:**
- Kolom F (Role) harus diisi dengan `admin`, `staff`, atau `user` (lowercase)
- Jika kosong, default adalah `user`
- Username (Kolom A) digunakan untuk login dan filtering data

### Sheet Biro Jasa

**Kolom:**
| A | B | C | D | E | F | G | H | I | J | K | **L** |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Timestamp | Layanan | Nama | Merek | Type | No. Kendaraan | Deskripsi | Progres | WhatsApp | Masa Aktif | STNK | **Username** |

**Contoh Data:**
```
Timestamp | Layanan | Nama    | Merek | Type | No. Kendaraan | Deskripsi | Progres | WhatsApp | Masa Aktif | STNK | Username
...       | STNK    | Budi    | ...   | ...  | B 1234 ABC    | ...       | Proses  | 8123456789| 2024-12-31 | ...  | budi
...       | STNK    | Andi    | ...   | ...  | B 5678 XYZ    | ...       | Selesai | 8123456789| 2024-11-30 | ...  | andi
...       | STNK    | Citra   | ...   | ...  | B 9012 DEF    | ...       | Proses  | 8123456789| 2025-01-15 | ...  | citra
```

**PENTING:**
- Kolom L (Username) digunakan untuk filtering data per user
- User hanya melihat data di mana kolom Username = username login mereka
- Admin dan Staff melihat semua data (tidak difilter)
- Saat import CSV, kolom Username otomatis diisi dengan username yang sedang login

### Sheet Desain

**Kolom:**
| A | B | C | D | E | F | G |
|---|---|---|---|---|---|---|
| Timestamp | Project | Deskripsi | Link Gambar | Tag | WhatsApp | Status |

### Sheet Percetakan

**Kolom:**
| A | B | C | D | E | F | G | H |
|---|---|---|---|---|---|---|---|
| Timestamp | Produk | Harga | Ikon | WhatsApp | Status | Keterangan | Min. Order |

### Sheet Boutique

**Kolom:**
| A | B | C | D | E | F | G |
|---|---|---|---|---|---|---|
| Judul | Kategori | Deskripsi | Harga | Min. Order | Gambar URL | Status |

---

## 📱 Setup WhatsApp Business API

### Langkah 1: Setup Meta Business Suite
1. Buka [Meta Business Suite](https://business.facebook.com/)
2. Login dengan akun Facebook bisnis Anda
3. Buat atau pilih Business Account yang sudah ada

### Langkah 2: Setup WhatsApp Business App
1. Di Meta Business Suite, buka **Settings** → **Business Assets**
2. Klik **Apps** → **Add** → **Create a new app**
3. Pilih **Business** category
4. Beri nama app (misal: "Natala Studio WA")
5. Setelah app dibuat, buka app tersebut

### Langkah 3: Setup WhatsApp Product
1. Di app dashboard, cari **WhatsApp** di product list
2. Klik **Set up** pada WhatsApp
3. Pilih **Business account** (sudah ada atau buat baru)
4. Pilih **Phone number** yang akan digunakan untuk mengirim pesan
5. Masukkan dan verifikasi nomor WhatsApp bisnis Anda
6. Catat **Phone Number ID** (dari WhatsApp settings)

### Langkah 4: Generate Access Token
1. Di WhatsApp app settings, buka **API Setup**
2. Scroll ke bawah ke **Access Token** section
3. Klik **Generate new token**
4. Pilih permission minimal: `whatsapp_business_messaging`
5. Copy **Access Token** yang dihasilkan
6. ⚠️ **PENTING**: Simpan token ini dengan aman! Jangan bagikan ke publik.

### Langkah 5: Isi Script Properties WhatsApp
`sendWABroadcast` membaca kredensial dari **Script Properties** (bukan hardcode di `Code.js`).
Buka Apps Script → **Project Settings → Script Properties**, lalu tambahkan:

| Property | Keterangan |
|---|---|
| `WA_ACCESS_TOKEN` | Access token dari Meta Business Suite > WhatsApp > API Setup |
| `WA_PHONE_NUMBER_ID` | Phone Number ID pengirim |
| `WA_API_VERSION` | Opsional, default `v18.0` |

Jika `WA_ACCESS_TOKEN`/`WA_PHONE_NUMBER_ID` belum diisi, broadcast mengembalikan error konfigurasi dengan jelas.

### Langkah 6: Test Number
1. Di WhatsApp settings, tambahkan nomor Anda sebagai **Test Number**
2. Kirim pesan test melalui API endpoint untuk verifikasi
3. Pastikan nomor test bisa menerima pesan dari API

### Format Nomor WhatsApp
- Sheet: Format `8xxx` atau `08xxx`
- Backend: Otomatis dikonversi ke `628xxx`
- Contoh:
  - `81234567890` → `6281234567890`
  - `081234567890` → `6281234567890`
  - `6281234567890` → `6281234567890` (tidak berubah)

---

## 🚀 Deployment

### Persiapan
1. Pastikan Google Sheet sudah di-setup dengan struktur yang benar
2. Pastikan kolom Role di sheet Users sudah diisi
3. Pastikan kolom Username di sheet Biro Jasa sudah ada

### Deploy dengan Clasp

```bash
# Masuk ke direktori script
cd D:\Proyek\Github\kirana-tanjung\script

# Push changes ke Google Apps Script
npx clasp push

# Deploy
npx clasp deploy
```

### Output yang Diharapkan
```
Pushed 6 files at [timestamp].
└─ appsscript.json
└─ Code.js
└─ dashboard.html
└─ google534188cf26a92a25.html
└─ index.html
└─ kuasa.html

Deployed [DEPLOYMENT_ID] @[VERSION]
```

### Sinkronisasi URL `/exec` ke Klien

Setiap deploy dapat menghasilkan URL `/exec` baru. Cukup salin URL terbaru ke
`gas-endpoint.txt` di root repo — `index.html` dan `www/index.html` membacanya
secara runtime via `fetch`, jadi iframe portal langsung mengikuti URL baru tanpa
edit file lain.

Untuk klien statis yang tidak bisa fetch (`flutter/lib/config.dart`), jalankan:

```bash
npm run sync:gas
```

Skrip ini memperbarui `index.html`, `www/index.html`, `flutter/lib/config.dart`,
dan menyalin `gas-endpoint.txt` ke `www/` untuk aplikasi Capacitor. File yang
disentuh:

- `index.html` — fallback iframe portal Vercel
- `www/index.html` — fallback iframe aplikasi Capacitor
- `flutter/lib/config.dart` — `AppConfig.databaseUrl`

---

## 🔧 Troubleshooting

### 1. Admin/Staff Tidak Melihat Semua Data

**Masalah:** Admin atau staff hanya melihat data difilter seolah-olah role user.

**Solusi:**
- Pastikan kolom **Role (Kolom F)** di sheet Users diisi dengan benar:
  - `admin` (lowercase) untuk admin
  - `staff` (lowercase) untuk staff
  - `user` (lowercase) untuk user
- Pastikan tidak ada spasi sebelum atau sesudah role
- Logout dan login kembali

### 2. User Tidak Melihat Data Apapun

**Masalah:** User login tapi tidak melihat data di tab Biro Jasa.

**Solusi:**
- Pastikan kolom **Username (Kolom L)** di sheet Biro Jasa diisi dengan username user
- Pastikan username di sheet Biro Jasa sama persis dengan username di sheet Users (case-insensitive)
- Cek kolom Username di sheet Biro Jasa: harus berisi username, bukan nama lengkap

### 3. Role Badge Tidak Muncul

**Masalah:** Tidak ada badge role setelah login.

**Solusi:**
- Refresh halaman browser
- Logout dan login kembali
- Cek console browser (F12) untuk error JavaScript

### 4. Tab Tidak Muncul untuk User

**Masalah:** User masih melihat semua tab (Desain, Percetakan, Boutique).

**Solusi:**
- Pastikan role di sheet Users adalah `user` (lowercase)
- Refresh halaman
- Pastikan frontend sudah di-deploy dengan versi terbaru

### 5. WhatsApp Broadcast Tidak Mengirim

**Masalah:** Broadcast selesai tapi pesan tidak terkirim.

**Solusi:**
- Pastikan WhatsApp Business API sudah di-setup dengan benar
- Cek Access Token dan Phone Number ID di Code.js
- Pastikan nomor test sudah ditambahkan di WhatsApp settings
- Cek logs di Apps Script console (View → Logs)
- Rate limit: Tunggu 1 detik antar pesan

### 6. Import CSV Gagal

**Masalah:** Import CSV mengembalikan error.

**Solusi:**
- Pastikan file CSV dalam format yang benar
- Pastikan header CSV sesuai dengan template
- Pastikan role user adalah `admin` (hanya admin yang bisa import)
- Cek ukuran file (maksimal 5MB)
- Cek logs di Apps Script console untuk error detail

### 7. Export CSV Password Muncul Plain Text

**Masalah:** Password di export CSV tidak disembunyikan.

**Solusi:**
- Ini sudah di-fix. Password akan muncul sebagai `***` di export
- Pastikan frontend di-deploy dengan versi terbaru

---

## 🔒 Security Notes

### Backend Validation
- Semua operasi CRUD divalidasi di backend berdasarkan role
- Tidak bisa bypass dengan mengirim request langsung (misal: via Postman)
- Username dikirim bersama setiap request untuk validasi

### Frontend Security
- Tombol dan fitur dihide berdasarkan role (UX)
- Role badge menunjukkan role saat ini
- Tab dihide/show berdasarkan role

### Defense in Depth
1. **Layer 1**: Frontend permission (hide UI elements)
2. **Layer 2**: Backend permission validation (enforce security)
3. **Layer 3**: Error handling yang jelas dan ter-log

### Self-Role Protection
- Admin tidak bisa mengubah role sendiri
- Mencegah admin menghapus akses sendiri

### Audit Trail
- Kolom username di sheet Biro Jasa berfungsi sebagai audit trail
- Bisa diketahui siapa yang menambahkan data tersebut
- Memudahkan tracking data per user

---

## 📝 CSV Export/Import Templates

### Desain
```csv
Project,Tag,Deskripsi,Status,WhatsApp
```

### Percetakan
```csv
Produk,Harga,Min. Order,Ikon,Status,Keterangan,WhatsApp
```

### Boutique
```csv
Judul,Kategori,Deskripsi,Harga,Min. Order,Status,Gambar URL
```

### Biro Jasa
```csv
Layanan,Nama,Merek,Type,No. Kendaraan,Deskripsi,Progres,Masa Aktif,Status,STNK,WhatsApp,Username
```

### Surat (Layanan Biro Jasa)
```csv
Judul,Kategori,Deskripsi,Harga,Diskon,Estimasi,Gambar URL,Status,PIC ID,Tipe Order
```

### IT & Web
```csv
Nama,Tag,Link Gambar,Deskripsi,WhatsApp,Status,Harga,Diskon,PIC ID,Tipe Order,Varian,Shopee URL,WA URL
```

### Orders
```csv
Order ID,Tanggal,Nama Pemesan,No WA,Divisi,PIC,Produk,Jasa,Varian,Qty,Total Estimasi,Status,Catatan
```

### Users
```csv
Username,Password,Nama,NIK,Alamat,Role
```

---

## 🔄 Version History

### v2.3.7 - Merge PR #16 & #17 ke Main + Endpoint GAS Baru
- **PR #16 merged** (`fix/biro-jasa-add-session-token` → `main`, merge `0961eba`): perbaikan submit tambah data Biro Jasa — `handleForm()` mengirim `window.currentUserSession?.token` ke `addDataToSheet` (bukan `username`) sehingga `requireSession()` backend valid, pencocokan sheet `Biro jasa`/`Biro Jasa` case-insensitive, tombol submit dipulihkan di sukses/gagal/error sinkron, dan `loadAdminData()` dipanggil setelah add berhasil.
- **PR #17 merged** (`feat/live-fuzzy-search` → `main`, merge `f4d46d1`): live fuzzy search — utilitas `window.KiranaSearch` (normalisasi NFKD, multi-word token, compact plat/ID, Levenshtein terbatas), dropdown saran `#mpSearch` (debounce 180ms, maks 10 item, badge divisi, highlight kata kunci), filter instan `#searchAdmin` & `#mpTrackingSearch`, modal detail `mpTrackingModal`, dan `deleteCatalogRow('Biro Jasa', row_index)`.
- **Resolusi konflik merge** mempertahankan perbaikan `main`: hardening CRUD `LockService` + response `{ success, status, message }` (PR #18), layout tabel `table-layout: fixed` tanpa scroll horizontal, tombol STNK Lihat/Kosong + Hapus + link WA di tabel Biro Jasa, placeholder `no. pemeriksaan` + atribut combobox ARIA, dan sanitasi endpoint publik.
- **Endpoint `/exec` baru diterapkan** (commit `7016ad6`): `gas-endpoint.txt` diperbarui lalu `npm run sync:gas` menyinkronkan fallback iframe `index.html` & `www/index.html`, copy `www/gas-endpoint.txt`, dan `flutter/lib/config.dart` (`AppConfig.databaseUrl`) — URL lama sudah nol di repo.
- **Verifikasi**: `node --check script/Code.js`, inline `<script>` check `script/index.html` & `script/dashboard.html`, `git diff --check`, dan `flutter analyze` (No issues found) hijau; kedua PR berstatus MERGED di GitHub dan `main` sudah ter-push. Perubahan GAS tetap perlu `clasp push` + redeploy.

### v2.3.6 - Hardening CRUD Biro Jasa, Live Fuzzy Search & Dokumentasi
- **Fix tambah Biro Jasa**: form admin kini mengirim `currentUserSession.token` (bukan `username`) ke `addDataToSheet`, sehingga `requireSession()` backend valid dan tombol submit tidak lagi nyangkut di `MENGIRIM...`; pengecekan nama sheet `Biro jasa`/`Biro Jasa` dibuat case-insensitive.
- **Backend CRUD lebih aman** (`script/Code.js`): `addDataToSheet`, `updateDataInSheet`, dan `deleteDataFromSheet` memakai `LockService.getScriptLock()` untuk mencegah race condition, validasi session konsisten, response distandardkan `{ success, status, message }`, dan mapping kolom Biro Jasa diselaraskan dengan header sheet.
- **Read path Biro Jasa distabilkan**: `getAllDataForDashboard` menormalkan alias header (`no_kendaraan`→`nomor_kendaraan`, `progres`→`durasi`, `masa_aktif`→`aktif`, `stnk`→`foto_stnk`) agar tabel Database Explorer, modal edit, dan export CSV membaca field yang sama.
- **Live & fuzzy search Database Explorer** (`#searchAdmin`): ditambahkan `window.KiranaSearch` untuk normalisasi spasi/tanda baca/capital, token matching multi-kata (`ambon hino`), substring/compact matching (`sb36580`→`SB36580G`, `xzu349`→`XZU349R-HKFTBD3`), dan fuzzy ketat hanya untuk token >= 4 karakter dengan similarity >= 75% / selisih maks 1–2.
- **Search admin lebih responsif**: input memakai `addEventListener('input')` + debounce 180ms (bukan hanya inline `onkeyup`), `window.filterAdminTable` diekspos, kata kunci tidak dihapus saat pindah tab, dan `renderAdminTable()` menerapkan ulang filter setelah data reload.
- **UI Database Explorer**: tabel `#tbodyJasa` kini punya tombol Hapus (`fa-trash`) yang memanggil `deleteCatalogRow('Biro Jasa', item.row_index)` — aman saat tabel sedang terfilter karena memakai nomor baris sheet, bukan index DOM.
- **Dokumentasi maintenance**: komentar JSDoc/blok Bahasa Indonesia ditambahkan di fungsi CRUD backend (`addDataToSheet`, `updateDataInSheet`, `deleteDataFromSheet`), handler frontend (`handleForm`, `deleteCatalogRow`, `openEditModal`, `submitEdit`), dan helper dashboard (`switchTab`, `resetVariantPickers`, init picker).
- **Verifikasi**: `node --check script/Code.js`, inline `<script>` check `script/index.html` & `script/dashboard.html`, dan `git diff --check` hijau; perubahan GAS tetap perlu `clasp push` + redeploy.

### v2.3.6 - Endpoint GAS Baru, Hardening CRUD Biro Jasa, Live Fuzzy Search & Dokumentasi
- **Endpoint `/exec` terbaru diterapkan** (PR #19): `gas-endpoint.txt` diperbarui lalu `npm run sync:gas` menyinkronkan fallback iframe `index.html` & `www/index.html`, copy `www/gas-endpoint.txt`, dan `flutter/lib/config.dart` (`AppConfig.databaseUrl`).
- **Fix tambah Biro Jasa** (PR #16): form admin mengirim `currentUserSession.token` (bukan `username`) ke `addDataToSheet`, sehingga `requireSession()` valid dan tombol submit tidak nyangkut di `MENGIRIM...`; pengecekan sheet `Biro jasa`/`Biro Jasa` case-insensitive.
- **Live & fuzzy search** (PR #17): `window.KiranaSearch` untuk normalisasi + token matching + fuzzy ketat; header `#mpSearch` dapat suggestion live, `#searchAdmin` memakai debounce + binding `input`, filter bertahan saat pindah tab/reload, dan hasil Biro Jasa membuka modal detail/lacak berkas.
- **Hardening CRUD Biro Jasa** (PR #18): `addDataToSheet`/`updateDataInSheet`/`deleteDataFromSheet` memakai `LockService`, response `{ success, status, message }`, validasi session konsisten, alias header Biro Jasa dinormalisasi untuk read/edit/export, tombol Hapus ditambahkan di `#tbodyJasa` berbasis `row_index`, dan fungsi CRUD diberi JSDoc.
- **Verifikasi**: `node --check`, inline `<script>` check, `git diff --check`, dan `npm run sync:gas` hijau; perubahan GAS tetap perlu `clasp push` + redeploy.


### v2.3.5 - Sidebar Admin, Tabel Anti-Sroll & Endpoint Baru
- **Navigasi sidebar admin** (`script/index.html`): menu dashboard dipindah ke panel samping kiri — Menu Utama (Analytics & Ringkasan, Order & Transaksi), Tambah Data (6 divisi), Database Explorer (8 item), Aksi Cepat (Export/Import/Broadcast WA), Keluar. Desktop: sidebar sticky `lg:sticky`; mobile: drawer overlay + backdrop + tombol Tutup/Escape (`aria-expanded`/`aria-modal` tersinkron). Semua handler existing (`switchTab`, `switchLogTab`, `exportCurrentTable`, dll) tetap dipakai — tidak ada ID/logic yang diubah.
- **Permission-aware sidebar**: `syncAdminNavVisibility()` me-*mirror* visibilitas tab explorer (Users, Pengaturan Web, per-divisi) dan tombol aksi mengikuti `ROLE_PERMISSIONS` + aturan tab Pengaturan; `syncAdminNavActive()` menyinkronkan highlight saat tab diganti dari dalam panel.
- **Tab duplikat dihilangkan**: bar pill `#explorerTabBar` (Database Explorer) dan `#formTabBar` (form divisi) disembunyikan via CSS — tombol tetap di DOM jadi tidak ada binding yang putus; header explorer menampilkan indikator `Database Explorer · {tab aktif}`.
- **Tabel tanpa scroll horizontal**: `table-layout: fixed` + `<colgroup>` proporsional (%) untuk 7 tabel explorer; `th`/`td` di-override `white-space:normal` + `overflow-wrap:anywhere` + `min-width:0`; sel Aksi `flex-wrap`; panel Orders (`#ordersTable`) ikut pola yang sama.
- **Responsif kolom**: ≤1279px `table-layout:auto` + kolom Deskripsi (Desain/Konveksi/Biro Jasa/Surat) & Alamat (Users) disembunyikan; ≤640px additionally Min. Order, Merek/Type/STNK/Username (Biro Jasa), NIK (Users) disembunyikan + padding sel dirapat.
- **Selector rapuh diperbaiki**: `applyRolePermissions` dari `.max-w-7xl > div:nth-child(2)` → `getElementById('panelAnalytics')`.
- **Endpoint `/exec` baru diterapkan**: `gas-endpoint.txt`, `www/gas-endpoint.txt`, fallback iframe `index.html` & `www/index.html`, dan `flutter/lib/config.dart` (`AppConfig.databaseUrl`) — URL lama sudah nol di repo.
- **Deploy GitHub Pages diperbaiki**: `.github/workflows/static.yml` artifact dibatasi ke `index.html`, `robots.txt`, `sitemap.xml`, `gas-endpoint.txt`, `www/` (sebelumnya `path: '.'` meng-upload `node_modules`/`flutter`/`.git` → deploy gagal/timeout); `.github/dependabot.yml` ditambah ekosistem `npm /script` dan `github-actions`.
- **Flutter (lihat section "Aplikasi Flutter — Update Terbaru")**: redesain homepage gaya marketplace (search, hero compact, category/sort chips, grid 2 kolom + bottom sheet detail), dashboard ringkas (`+ Tambah` + bottom sheet divisi, KPI strip, TabBar scroll aman), Order & Transaksi dengan filter/stepper status/kwitansi PDF lokal (`pdf`+`printing`), stepper tracking Biro Jasa, perbaikan mapping index nav & role `user`.
- **Diketahui**: penulisan Orders dari Flutter masih menunggu endpoint HTTP baru di `Code.js` (`Orders` belum didukung `addData`/`updateData` via `doGet`).

### v2.3.4 - Integrasi Endpoint, CMS Pengaturan & Hardening
- **Satu sumber URL `/exec`**: `gas-endpoint.txt` — `index.html`/`www/index.html` membacanya runtime via `fetch`; `sync-gas-url.js` (`npm run sync:gas`) menyinkronkan fallback HTML + `flutter/lib/config.dart`
- **Dead code dihapus**: `doPost` dan `doGet?action=kuasa` di `Code.js` (tidak dipakai klien manapun); duplikat `initVariantPickers`/`VP_PRESETS` di `dashboard.html`
- **`www/` dikeluarkan dari `.gitignore`**: aset Capacitor (`index.html`, `Kirana.png`, `materai.png`) kini ikut ter-track agar build baru tidak kosong
- **WA Broadcast via Script Properties**: `sendWABroadcast` membaca `WA_ACCESS_TOKEN`, `WA_PHONE_NUMBER_ID`, dan `WA_API_VERSION` (opsional) dari Script Properties dengan guard error jelas — placeholder hardcode dihapus
- **CMS Pengaturan Web**: sheet `Pengaturan` (kolom `key`, `label`, `value`, `group`) → `siteConfig` di `getMarketplaceData()` dan `pengaturan` di `getAllDataForDashboard()`; `saveSiteConfig()` khusus role ADMIN (upsert per key); tab **Pengaturan Web** baru di Database Explorer dengan form per-group, tombol Tambah Parameter & Simpan Pengaturan
- **`data-config` di frontend publik**: logo, brand, hero, promo bar, footer (copyright, alamat, jam operasional), serta judul & deskripsi tiap divisi — `applySiteConfig()` mengisi dari sheet dengan fallback HTML bawaan; `show_tracking_section` mengatur visibilitas section Lacak Berkas

### v2.3.2 - Hotfix Kualitas Kode & Stabilitas
- **Surat Kuasa → iframe**: `previewKuasa()` kini memakai `<iframe id="iframeKuasa">` + `srcdoc` (pola sama seperti Kwitansi); data kendaraan/PIC di-inject via string-replace `fillSpan()` sebelum render; `kuasa.html` print CSS disederhanakan untuk konteks iframe + guard `__kuPrint()` anti double-print
- **Failure handler `google.script.run`**: ditambahkan ke `getAllDataForDashboard`, `deleteOrderAdmin`, `deleteDataFromSheet`, `updateDataInSheet` (submit edit), dan `renderAdminTable` (sekarang hide loader + toast saat gagal)
- **Fetch vs render dipisah**: `loadAdminData()` (fetch + guard `document.hidden` & modal terbuka) vs `renderAdminTable()` (render murni dari `currentData`) — interval auto-refresh 5 menit tidak lagi boros request saat tab tidak terlihat
- **Marquee tanpa clone DOM**: `cloneNode(true)` dihapus; auto-scroll wrap-around saat mentok — tidak ada lagi kartu produk ganda di DOM/search
- **`submitEdit` whitelist per sheet**: `CASE_PRESERVE` map eksplisit — field case-sensitive (`*_url`, `gambar_url`, `varian`, `deskripsi`, `catatan`, `password`) tidak lagi ter-`toUpperCase()`
- **`handleForm` dashboard**: `withFailureHandler` + `resetVariantPickers()` — tombol tidak nyangkut disabled & picker ter-reset saat submit gagal
- **Dead code**: `formatCurrency` sisa migrasi `adminPriceCell` dihapus

### v2.3.1 - Hotfix & Dark Mode
- **Kwitansi tanpa looping cetak**: modal memakai `<iframe id="iframeKwitansi">` + `srcdoc`; `printKwitansi()` pakai lock 1,5 detik dan memanggil `iframe.contentWindow.__kwitansiPrint()`; `kwitansi.html` punya guard `__kwIsPrinting` + reset `afterprint`
- **Search bar tunggal**: input `mpSearch` di header tampil di semua ukuran layar; blok `mpSearchMobile` duplikat dihapus
- **Kontras dark mode**: aturan `.dark` global untuk `#dashboardView` (form, input, select, label), tabel Explorer & Orders, tab aktif, modal edit, dan variant picker — teks terang di kartu gelap, input `bg-slate-800`-equivalent `#1e293b`

### v2.3.0 - Thumbnail Explorer, Varian & Status Stok
- **`renderExplorerThumb()`**: helper thumbnail `w-12 h-12` untuk semua tab katalog (IT, Percetakan, Konveksi, Fashion, Surat) — dukung URL gambar, ikon FA, dan fallback ikon per divisi; `loading="lazy"` + `onerror` fallback
- **Checklist Varian**: `VP_PRESETS` + `initVariantPickers()` — tombol multi-select ukuran (XS–XXXL, All/Custom Size, 28–40) dengan input ukuran custom + tombol Reset; dipakai di form tambah (`dashboard.html`) dan modal edit (`index.html`); nilai tetap string koma
- **Status Stok `Tersedia`/`Habis`**: dropdown status produk (Boutique & Fashion) dinormalisasi — `READY`/`AKTIF`/`SELESAI`→`Tersedia`, `HABIS`→`Habis`; `statusBadge()` mengenali `TERSEDIA`/`HABIS`
- **Tombol modal produk**: grid `sm:grid-cols-2/3`, tinggi seragam `min-h-[46px]`, label ringkas (`Tambah ke Keranjang`, `Beli di Shopee`, `Pesan via WA`), dark-mode safe

### v2.3 - Perbaikan UI
- Tab bar Database Explorer `flex-wrap` agar tidak merusak navbar
- Modal produk: tombol X kontras, layout `max-h-[90vh]` tanpa scroll desktop

### v2.2 - Diskon Persen
- **Kolom `diskon`** (0–100%) di kelima sheet katalog; backend menghitung `harga_final = harga - harga*diskon/100`
- **Tampilan**: Badge `-X%`, harga asli dicoret + harga final di kartu, modal, dan kolom harga Database Explorer
- **Keranjang & Orders**: `priceNum()` memprioritaskan `harga_final` → subtotal otomatis pakai harga diskon
- **Form**: Input Diskon (%) di dashboard.html (5 tab) dan modal edit index.html

### v2.1 - Katalog Surat & Link Dinamis
- **Katalog Biro Jasa → sheet `Surat`**: Kolom A–I (`judul, kategori, deskripsi, harga, estimasi, gambar_url, status, pic_id, tipe_order`); `MP_JASA` hardcode dihapus
- **`shopee_url` & `wa_url`**: Kolom opsional di IT, Percetakan, Boutique, Fashion, Surat — tombol Shopee hanya muncul jika URL valid; `wa_url` mengarahkan WA langsung (fallback `wa.me/PIC`)
- **`setOptionalUrlCols()`**: Helper backend menulis kolom opsional by header name (case-insensitive), aman jika kolom belum ada
- **PIC `sahri`**: Fallback `no_wa` ke PIC pertama jika belum `is_pic`, agar tombol WA selalu aktif

### v2.0 - Marketplace & Orders Management
- **TATA KELOLA ORDER**: Tabel Orders dengan filter, status inline (BARU/DIPROSES/SELESAI/DIBATALKAN), CRUD order, tombol Kwitansi & follow-up WA
- **Kwitansi Pembayaran**: File baru `kwitansi.html` + `getKwitansiHtml()` backend (pola sama seperti Surat Kuasa), nomor kwitansi `KP/DDMMYYYY/xxxx`, terbilang otomatis, stempel LUNAS jika SELESAI
- **Analytics Orders**: KPI orders + chart doughnut status, bar per divisi, tren bulanan
- **Modal Detail Produk**: Layout split 2 kolom, gambar `object-contain`, tombol Shopee/WA dinamis
- **Database Explorer**: Tab baru **Surat (Layanan)**; tabel IT & Web 7 kolom (gambar, tag/tipe, harga/varian, deskripsi, WA, status, aksi)

### v1.5 - Critical Bug Fix (Username Parameter)
- **Bug**: Frontend mengirim `nama` (nama lengkap) ke backend, tapi backend mencari role berdasarkan `username` (kolom A di sheet Users)
- **Impact**: Semua user dianggap sebagai role default (`user`), menyebabkan admin/staff juga difilter data
- **Fix**:
  - Update `checkLogin()` backend untuk mengembalikan `username` di response
  - Update frontend session storage untuk menyimpan `username` dan `nama` secara terpisah
  - Update semua backend function calls untuk menggunakan `window.currentUserSession?.username`:
    - `getAllDataForDashboard(username)`
    - `updateDataInSheet(..., username)`
    - `addDataToSheet(..., username)`
    - `deleteDataFromSheet(..., username)`
    - `importDataFromCSV(..., username)`
    - `sendWABroadcast(..., username)`
    - `updateUserRole(..., requestUsername)`
- **Result**: Admin dan Staff sekarang benar-benar melihat semua data, User hanya melihat data sendiri (berdasarkan kolom Username di sheet Biro Jasa)

### v1.4 - Bug Fixes
- Fix username vs nama confusion in backend calls
- Update all backend functions to use username parameter
- Fix session storage to include username
- Update getAllDataForDashboard to properly filter by role

### v1.3 - User-Specific Data Filtering
- Kolom Username di sheet Biro Jasa (Kolom L)
- Filtering data per user untuk role user
- Admin & Staff tetap view semua data
- Update backend untuk username-based filtering

### v1.2 - Role Management
- Role system (Admin, Staff, User)
- Backend validation
- Frontend permission enforcement
- Users tab untuk admin

### v1.1 - Phase 1 Implementation
- Analytics Dashboard
- Export Data (CSV)
- Import Data (CSV)
- WA Broadcast Notification

### v1.0 - Initial Audit
- Audit fitur yang sudah ada
- Rekomendasi fitur tambahan

---

## 📞 Support

Untuk bantuan atau pertanyaan:
- Cek logs di Apps Script console (View → Logs)
- Cek console browser (F12) untuk error JavaScript
- Pastikan struktur sheet sesuai dokumentasi
- Pastikan role di sheet Users diisi dengan benar

---

**Generated with [Nobyta](https://bot-hunting.vercell.app)**
