function doGet(e) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();

  if (e.parameter.action === 'login') {
    const result = checkLogin(e.parameter.username, e.parameter.password);
    return ContentService.createTextOutput(JSON.stringify(result))
      .setMimeType(ContentService.MimeType.JSON);
  }

  if (e.parameter.action === 'verifySession') {
    const session = verifySessionToken(e.parameter.sessionToken);
    return ContentService.createTextOutput(JSON.stringify({
      success: !!session,
      username: session ? session.username : '',
      role: session ? session.role : 'user'
    })).setMimeType(ContentService.MimeType.JSON);
  }

  // Daftar PIC publik untuk marketplace — hanya field aman.
  if (e.parameter.action === 'getPublicPICs') {
    const pics = getPublicPICList(SpreadsheetApp.getActiveSpreadsheet());
    return ContentService.createTextOutput(JSON.stringify({ success: true, pics: pics }))
      .setMimeType(ContentService.MimeType.JSON);
  }

  // Handler untuk permintaan API JSON dari Flutter/Android
  if (e.parameter.action === 'getData') {
    const data = getAllDataForDashboard(e.parameter.sessionToken);
    return ContentService.createTextOutput(JSON.stringify(data))
      .setMimeType(ContentService.MimeType.JSON);
  }

  if (e.parameter.action === 'updateData') {
    const result = updateDataInSheet(
      e.parameter.sheetName,
      e.parameter.rowIndex,
      e.parameter,
      e.parameter.sessionToken
    );
    return ContentService.createTextOutput(JSON.stringify(result))
      .setMimeType(ContentService.MimeType.JSON);
  }

  if (e.parameter.action === 'addData') {
    const result = addDataToSheet(e.parameter.sheetName, e.parameter, e.parameter.sessionToken);
    return ContentService.createTextOutput(JSON.stringify(result))
      .setMimeType(ContentService.MimeType.JSON);
  }

  if (e.parameter.action === 'deleteData') {
    const result = deleteDataFromSheet(e.parameter.sheetName, e.parameter.rowIndex, e.parameter.sessionToken);
    return ContentService.createTextOutput(JSON.stringify(result))
      .setMimeType(ContentService.MimeType.JSON);
  }

  // Ambil data publik untuk tampilan awal (marketplace dimuat via google.script.run)
  const template = HtmlService.createTemplateFromFile('index');

  return template.evaluate()
    .setTitle('Natala Studio — by CV. Kirana Tanjung Pelakar')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1')
    .setXFrameOptionsMode(HtmlService.XFrameOptionsMode.ALLOWALL);
}

function checkLogin(username, password) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const userSheet = ss.getSheetByName("Users");
  if (!userSheet) {
    return { success: false, message: "Sheet Users tidak ditemukan." };
  }

  const inputUsername = String(username || '').trim().toLowerCase();
  const inputPassword = String(password || '');

  const cache = CacheService.getScriptCache();
  const lockKey = "lock_" + inputUsername;
  const attemptKey = "attempts_" + inputUsername;

  if (cache.get(lockKey)) {
    return { success: false, message: "Terlalu banyak percobaan gagal. Akun dikunci sementara (5 menit)." };
  }

  const userData = userSheet.getDataRange().getValues();

  for (let i = 1; i < userData.length; i++) {
    const dbUsername = String(userData[i][0]).trim().toLowerCase();
    const dbPassword = String(userData[i][1]).trim();

    if (dbUsername === inputUsername) {
      if (verifyUserPassword(dbUsername, inputPassword, dbPassword)) {
        cache.remove(attemptKey);
        // Migrasi mulus: hash lama (plaintext / SHA-256 tanpa salt) langsung
        // ditulis ulang sebagai hash bersalt versi 2.
        if (dbPassword && dbPassword.indexOf('v2$') !== 0) {
          try {
            userSheet.getRange(i + 1, 2).setValue(hashPasswordSalted(dbUsername, inputPassword));
          } catch (e) {
            console.error("Password rehash error:", e);
          }
        }
        return {
          success: true,
          sessionToken: createUserSession(userData[i][0]),
          username: userData[i][0], // Tambahkan username ke response
          nama: userData[i][2],
          nik: userData[i][3] || '',
          alamat: userData[i][4] || '',
          role: String(userData[i][5] || 'user').trim().toLowerCase() // Normalisasi role agar konsisten
        };
      }
    }
  }

  let attempts = parseInt(cache.get(attemptKey) || "0", 10) + 1;
  if (attempts >= 5) {
    cache.put(lockKey, "locked", 300);
    cache.remove(attemptKey);
    return { success: false, message: "Terlalu banyak percobaan gagal. Akun dikunci selama 5 menit." };
  } else {
    cache.put(attemptKey, String(attempts), 600);
  }
  return { success: false, message: "Akses Ditolak! Cek kembali Username/Password." };
}

function hashPassword(password) {
  const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, password, Utilities.Charset.UTF_8);
  return digest.map(function(byte) {
    return ('0' + (byte & 0xFF).toString(16)).slice(-2);
  }).join('');
}

// ============================================================
// SESSION TOKEN & PASSWORD HASH BERSALT
// ============================================================

// CacheService membatasi TTL maksimal 6 jam (21600 detik).
const SESSION_TTL_SECONDS = 21600;

/**
 * Verifikasi password terhadap nilai tersimpan di sheet Users.
 * Mendukung migrasi mulus dari format lama:
 *   1. plaintext              -> dbPassword === inputPassword
 *   2. SHA-256 tanpa salt     -> dbPassword === hashPassword(input)
 *   3. SHA-256 bersalt (v2)   -> dbPassword === 'v2$' + hash(salt|password)
 */
function verifyUserPassword(username, inputPassword, storedPassword) {
  const db = String(storedPassword || '').trim();
  const input = String(inputPassword || '');
  if (!db || !input) return false;
  if (db === input) return true; // legacy plaintext
  if (db === hashPassword(input)) return true; // legacy unsalted SHA-256
  if (db === hashPasswordSalted(username, input)) return true; // v2 salted
  return false;
}

/** Static server secret untuk salt — isi AUTH_SECRET di Script Properties. */
function getAuthSecret() {
  try {
    return PropertiesService.getScriptProperties().getProperty('AUTH_SECRET') || '';
  } catch (e) {
    return '';
  }
}

/** Hash password baru: SHA-256(username|AUTH_SECRET|password) dengan prefix 'v2$'. */
function hashPasswordSalted(username, password) {
  const salt = String(username || '').trim().toLowerCase() + '|' + getAuthSecret();
  return 'v2$' + hashPassword(salt + '|' + String(password || ''));
}

/** Buat session token acak dan simpan mapping token -> {username, role}. */
function createUserSession(username) {
  const token = Utilities.getUuid();
  const role = getUserRole(username);
  CacheService.getScriptCache().put(
    'session_' + token,
    JSON.stringify({ username: String(username), role: role }),
    SESSION_TTL_SECONDS
  );
  return token;
}

/**
 * Verifikasi session token. Mengembalikan {username, role} bila valid,
 * null bila token kosong / tidak dikenal / kedaluwarsa.
 * Role selalu di-resolve ulang dari sheet Users agar perubahan role langsung berlaku.
 */
function verifySessionToken(token) {
  try {
    const raw = CacheService.getScriptCache().get('session_' + String(token || '').trim());
    if (!raw) return null;
    const session = JSON.parse(raw);
    if (!session || !session.username) return null;
    return { username: String(session.username), role: getUserRole(session.username) };
  } catch (e) {
    return null;
  }
}

/** Wajibkan session token valid — lempar error bila tidak. */
function requireSession(sessionToken) {
  const session = verifySessionToken(sessionToken);
  if (!session) {
    throw new Error('Session tidak valid atau sudah kedaluwarsa. Silakan login ulang.');
  }
  return session;
}

function getSheetData(ss, sheetName) {
  const sheet = ss.getSheetByName(sheetName.trim());
  if (!sheet) return [];
  const range = sheet.getDataRange();
  const values = range.getValues();
  if (values.length <= 1) return []; // Hanya header saja
  
  const headers = values.shift();
  // Normalisasi header menjadi key yang bersih (contoh: "No. Whatsapp" -> "no_whatsapp")
  const keys = headers.map(h => h.toString().trim().toLowerCase().replace(/[^a-z0-9]/g, '_').replace(/_+/g, '_').replace(/^_+|_+$/g, ''));

  return values.map((row, idx) => {
    const obj = { row_index: idx + 2 }; // Baris di sheet mulai dari 1, plus header jadi idx + 2
    headers.forEach((header, i) => {
      const key = keys[i];
      let val = row[i];
      if (val instanceof Date) {
        const dateFormat = (key === 'timestamp') ? "yyyy-MM-dd HH:mm" : "yyyy-MM-dd";
        val = Utilities.formatDate(val, Session.getScriptTimeZone(), dateFormat);
      }
      obj[key] = (val === undefined || val === null) ? "" : val;
    });
    return obj;
  }).filter(item => {
    // Filter baris yang benar-benar kosong (kecuali row_index)
    return Object.keys(item).some(k => k !== 'row_index' && item[k] !== "");
  });
}
/**
 * Menyamakan nama sheet dari client (termasuk alias lama dari Flutter v1.1.3).
 * "Desain" -> "IT" ; "Biro Jasa" -> nama sheet aktual.
 */
function canonicalSheetName(name) {
  const n = String(name || '').trim();
  const lower = n.toLowerCase();
  if (lower === 'desain' || lower === 'it' || lower === 'it & web') return 'IT';
  if (lower === 'biro jasa' || lower === 'birojasa' || lower === 'biro jasa & administrasi kendaraan') {
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    return ss.getSheetByName('Biro Jasa') ? 'Biro Jasa' : 'Biro jasa';
  }
  // Alias untuk katalog layanan Surat (Biro Jasa)
  if (lower === 'layanan surat' || lower === 'surat' || lower === 'biro jasa layanan') return 'Surat';
  return n;
}

/** Parse angka format Indonesia ("150.000" / "150,5" / "Rp 150.000") → number. */
function parseNum(v) {
  let s = String(v == null ? '' : v).replace(/[^\d,.\-]/g, '');
  if (!s) return 0;
  if (s.indexOf(',') > -1 && s.indexOf('.') > -1) s = s.replace(/\./g, '').replace(',', '.');
  else if (s.indexOf(',') > -1) s = s.replace(',', '.');
  else s = s.replace(/\./g, '');
  const n = parseFloat(s);
  return isNaN(n) ? 0 : n;
}

/** Diskon persen 0–100 dari sel sheet (boleh "10" atau "10%"). */
function diskonPct(v) {
  const n = parseNum(v);
  if (isNaN(n) || n <= 0) return 0;
  return Math.min(100, Math.round(n));
}

/** Harga final setelah diskon. */
function hargaFinal(harga, diskon) {
  return diskon > 0 ? Math.round(harga - (harga * diskon / 100)) : harga;
}

/**
 * Tulis kolom opsional shopee_url, wa_url & diskon berdasarkan nama header baris 1.
 * Tidak mengubah kapitalisasi URL; no-op jika kolom tidak ada di sheet.
 */
function setOptionalUrlCols(sheet, row, formData) {
  try {
    const lastCol = sheet.getLastColumn();
    if (lastCol < 1) return;
    const headers = sheet.getRange(1, 1, 1, lastCol).getValues()[0]
      .map(h => String(h || '').trim().toLowerCase());
    ['shopee_url', 'wa_url', 'diskon'].forEach(function (key) {
      const ci = headers.indexOf(key);
      if (ci !== -1) {
        sheet.getRange(row, ci + 1).setValue(String(formData[key] || ''));
      }
    });
  } catch (e) { /* abaikan */ }
}

/**
 * [BIRO JASA - CREATE/UMUM] Menyimpan satu baris data baru ke sheet tujuan.
 * Untuk sheet "Biro Jasa" urutan kolom wajib: Timestamp, Layanan, Nama, Merek,
 * Type, No. Kendaraan, Deskripsi, Progres, WhatsApp, Masa Aktif, STNK, Username.
 * Menggunakan LockService agar appendRow tidak bentrok saat request bersamaan.
 * @param {string} sheetName Nama sheet kanonis (mis. "Biro Jasa").
 * @param {Object} formData Payload form; untuk Biro Jasa memakai key layanan,
 *   nama, merek, type, nomor_kendaraan, deskripsi, durasi, whatsapp, aktif,
 *   foto_stnk.
 * @param {string} sessionToken Token sesi dari login; divalidasi via requireSession.
 * @returns {{success:boolean,status:string,message:string}} Status 'success'|'error'.
 */
function addDataToSheet(sheetName, formData, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    const username = session.username;
    sheetName = canonicalSheetName(sheetName);
    // Validate permission
    let permission = '';
    if (sheetName === "IT") permission = 'canEditDesain';
    else if (sheetName === "Percetakan") permission = 'canEditPrint';
    else if (sheetName === "Boutique") permission = 'canEditBoutique';
    else if (sheetName === "Fashion") permission = 'canEditFashion';
    else if (sheetName === "Biro Jasa" || sheetName === "Biro jasa") permission = 'canEditJasa';
    else if (sheetName === "Surat") permission = 'canEditJasa';

    if (permission) {
      checkPermission(username, permission);
    }

    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ss.getSheetByName(sheetName);
    if (!sheet) throw new Error("Sheet tidak ditemukan: " + sheetName);
    const timestamp = new Date();

    let rowData = [];
    if (sheetName === "IT") {
      rowData = [timestamp, formData.nama, formData.deskripsi, formData.linkgambar, formData.tag, formData.whatsapp, formData.status];
    } else if (sheetName === "Surat") {
      rowData = [formData.judul, formData.kategori || 'BIRO JASA', formData.deskripsi, formData.harga, formData.estimasi, formData.gambar_url, formData.status || 'LAYANAN', formData.pic_id || 'sahri', formData.tipe_order || 'quote'];
    } else if (sheetName === "Fashion") {
      rowData = [formData.judul, formData.kategori || 'FASHION', formData.deskripsi, formData.harga, formData.stok, formData.gambar_url, formData.status || 'Ready', formData.pic_id || 'nia', formData.tipe_order || 'direct', formData.varian || '', formData.shopee_url || ''];
    } else if (sheetName === "Percetakan") {
      rowData = [timestamp, formData.deskripsi, formData.harga, formData.ikon, formData.whatsapp, formData.status, formData.keterangan, formData.min_order];
    } else if (sheetName === "Boutique") {
      rowData = [formData.judul, formData.kategori, formData.deskripsi, formData.harga, formData.min_order, formData.gambar_url, formData.status, formData.pic_id || '', formData.tipe_order || '', formData.varian || ''];
    } else if (sheetName.toLowerCase() === "biro jasa") {
      rowData = [timestamp, formData.layanan, formData.nama, formData.merek, formData.type, formData.nomor_kendaraan, formData.deskripsi, formData.durasi, formData.whatsapp, formData.aktif, formData.foto_stnk, username || ""];
    } else {
      throw new Error("Sheet tidak didukung: " + sheetName);
    }

    // Field opsional di ekor sheet (tidak menggeser kolom lama untuk Flutter).
    // IT: harga, pic_id, tipe_order, varian | Percetakan: pic_id, tipe_order
    const tailExtras = (sheetName === "IT")
      ? [formData.harga, formData.pic_id, formData.tipe_order, formData.varian]
      : (sheetName === "Percetakan" ? [formData.pic_id, formData.tipe_order] : []);
    let colIdx = rowData.length;
    const lastCol = sheet.getLastColumn();
    while (colIdx < lastCol && tailExtras.length) {
      rowData.push(tailExtras.shift() || '');
      colIdx++;
    }
    if (rowData.length > lastCol) rowData = rowData.slice(0, lastCol);

    const lock = LockService.getScriptLock();
    try {
      lock.waitLock(30000);
      sheet.appendRow(rowData);
      setOptionalUrlCols(sheet, sheet.getLastRow(), formData);
    } finally {
      try { lock.releaseLock(); } catch (e) {}
    }
    return { success: true, status: 'success', message: "Data berhasil ditambahkan ke " + sheetName };
  } catch (e) {
    console.error("Add data error:", e);
    return { success: false, status: 'error', message: e.toString() };
  }
}

/**
 * [BIRO JASA - DELETE/UMUM] Menghapus satu baris data berdasarkan row_index sheet.
 * rowIndex adalah nomor baris absolut di Google Sheets (bukan index DOM), sehingga
 * aman dipakai saat tabel frontend sedang terfilter. Mutasi dibungkus LockService.
 * @param {string} sheetName Nama sheet kanonis.
 * @param {number|string} rowIndex Nomor baris sheet (>=2).
 * @param {string} sessionToken Token sesi; wajib punya izin canDeleteData.
 * @returns {{success:boolean,status:string,message:string}}
 */
function deleteDataFromSheet(sheetName, rowIndex, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    // Validate permission - only admin can delete
    checkPermission(session.username, 'canDeleteData');

    sheetName = canonicalSheetName(sheetName);
    const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(sheetName);
    if (!sheet) throw new Error("Sheet tidak ditemukan: " + sheetName);
    const row = parseInt(rowIndex);
    if (!Number.isInteger(row) || row < 2 || row > sheet.getLastRow()) {
      throw new Error("Nomor baris data tidak valid");
    }
    const lock = LockService.getScriptLock();
    try {
      lock.waitLock(30000);
      sheet.deleteRow(row);
    } finally {
      try { lock.releaseLock(); } catch (e) {}
    }
    return { success: true, status: 'success', message: "Data berhasil dihapus." };
  } catch (e) {
    console.error("Delete data error:", e);
    return { success: false, status: 'error', message: "Gagal menghapus data: " + e.toString() };
  }
}

/**
 * [BIRO JASA - UPDATE/UMUM] Memperbarui baris data existing di sheet tujuan.
 * Untuk "Biro Jasa", kolom 2-12 ditulis ulang sesuai urutan header (Timestamp di
 * kolom 1 tidak diubah). Username/petugas selalu diambil dari session, bukan input.
 * Seluruh penulisan range dibungkus LockService untuk mencegah race condition.
 * @param {string} sheetName Nama sheet kanonis.
 * @param {number|string} rowIndex Nomor baris sheet (>=2).
 * @param {Object} formData Payload edit; Biro Jasa memakai key yang sama dengan create.
 * @param {string} sessionToken Token sesi; wajib punya izin edit per divisi.
 * @returns {{success:boolean,status:string,message:string}}
 */
function updateDataInSheet(sheetName, rowIndex, formData, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    const username = session.username;
    sheetName = canonicalSheetName(sheetName);
    // Validate permission
    let permission = '';
    if (sheetName === "IT") permission = 'canEditDesain';
    else if (sheetName === "Percetakan") permission = 'canEditPrint';
    else if (sheetName === "Boutique") permission = 'canEditBoutique';
    else if (sheetName === "Fashion") permission = 'canEditFashion';
    else if (sheetName === "Biro Jasa" || sheetName === "Biro jasa") permission = 'canEditJasa';
    else if (sheetName === "Surat") permission = 'canEditJasa';

    if (permission) {
      checkPermission(username, permission);
    }
    // Kolom petugas selalu diambil dari session, bukan input klien.
    formData.username = username;

    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ss.getSheetByName(sheetName);
    if (!sheet) throw new Error("Sheet tidak ditemukan");
    const row = parseInt(rowIndex);
    if (!Number.isInteger(row) || row < 2 || row > sheet.getLastRow()) {
      throw new Error("Nomor baris data tidak valid");
    }

    const lock = LockService.getScriptLock();
    lock.waitLock(30000);
    try {
    // Mapping kolom sesuai struktur (Kolom 1 adalah Timestamp, jangan diubah)
    let rowData = [];
    const lname = sheetName.toLowerCase();
    if (lname === "surat") {
      rowData = [[formData.judul, formData.kategori || 'BIRO JASA', formData.deskripsi, formData.harga, formData.estimasi, formData.gambar_url, formData.status || 'LAYANAN', formData.pic_id || 'sahri', formData.tipe_order || 'quote']];
      sheet.getRange(row, 1, 1, 9).setValues(rowData);
    } else if (lname === "it") {
      rowData = [[formData.nama, formData.deskripsi, formData.linkgambar, formData.tag, formData.whatsapp, formData.status]];
      sheet.getRange(row, 2, 1, 6).setValues(rowData);
      // Kolom opsional di ekor: harga, pic_id, tipe_order, varian (jika sheet punya)
      const itExtras = [formData.harga, formData.pic_id, formData.tipe_order, formData.varian];
      if (sheet.getLastColumn() >= 11) {
        sheet.getRange(row, 8, 1, 4).setValues([itExtras]);
      }
    } else if (lname === "fashion") {
      rowData = [[formData.judul, formData.kategori || 'FASHION', formData.deskripsi, formData.harga, formData.stok, formData.gambar_url, formData.status || 'Ready', formData.pic_id || 'nia', formData.tipe_order || 'direct', formData.varian || '', formData.shopee_url || '']];
      sheet.getRange(row, 1, 1, 11).setValues(rowData);
    } else if (lname === "percetakan") {
      rowData = [[formData.deskripsi, formData.harga, formData.ikon, formData.whatsapp, formData.status, formData.keterangan, formData.min_order]];
      sheet.getRange(row, 2, 1, 7).setValues(rowData);
      // Kolom opsional di ekor: pic_id, tipe_order (jika sheet punya)
      if (sheet.getLastColumn() >= 10) {
        sheet.getRange(row, 9, 1, 2).setValues([[formData.pic_id || '', formData.tipe_order || '']]);
      }
    } else if (sheetName.toLowerCase() === "boutique") {
      rowData = [[formData.judul, formData.kategori, formData.deskripsi, formData.harga, formData.min_order, formData.gambar_url, formData.status, formData.pic_id || '', formData.tipe_order || '', formData.varian || '']];
      sheet.getRange(row, 1, 1, 10).setValues(rowData);
    } else if (sheetName.toLowerCase() === "biro jasa") {
      rowData = [[formData.layanan, formData.nama, formData.merek, formData.type, formData.nomor_kendaraan, formData.deskripsi, formData.durasi, formData.whatsapp, formData.aktif, formData.foto_stnk, formData.username || ""]];
      sheet.getRange(row, 2, 1, 11).setValues(rowData);
    } else {
      throw new Error("Sheet tidak didukung: " + sheetName);
    }

    setOptionalUrlCols(sheet, row, formData);
    } finally {
      try { lock.releaseLock(); } catch (e) {}
    }
    return { success: true, status: 'success', message: "Data berhasil diperbarui!" };
  } catch (e) {
    console.error("Update data error:", e);
    return { success: false, status: 'error', message: "Gagal memperbarui data: " + e.toString() };
  }
}

// Fungsi untuk menyertakan konten file HTML lain (untuk kerapian)
function include(filename) {
  return HtmlService.createHtmlOutputFromFile(filename).getContent();
}
// --- CMS Pengaturan Website (sheet "Pengaturan": key, label, value, group) ---
const PENGATURAN_HEADERS = ['key', 'label', 'value', 'group'];

function ensurePengaturanSheet(ss) {
  let sheet = ss.getSheetByName("Pengaturan");
  if (!sheet) {
    sheet = ss.insertSheet("Pengaturan");
    sheet.appendRow(PENGATURAN_HEADERS);
    sheet.getRange(1, 1, 1, PENGATURAN_HEADERS.length).setFontWeight("bold");
  }
  return sheet;
}

/** Daftar baris pengaturan lengkap (row_index, key, label, value, group) untuk panel Admin. */
function getPengaturanRows(ss) {
  return getSheetData(ss, "Pengaturan")
    .filter(function (r) { return String(r.key || '').trim() !== ''; })
    .map(function (r) {
      return {
        row_index: r.row_index,
        key: String(r.key || '').trim(),
        label: String(r.label || '').trim(),
        value: r.value == null ? '' : r.value,
        group: String(r.group || '').trim() || 'LAINNYA'
      };
    });
}

/** Map key -> value untuk konsumsi publik (siteConfig). */
function getSiteConfigMap(ss) {
  const map = {};
  getPengaturanRows(ss).forEach(function (r) { map[r.key] = r.value; });
  return map;
}

/**
 * Simpan update pengaturan web dari panel Admin.
 * updates: array of { key, label, value, group }.
 * Update kolom value berdasarkan key; tambah baris baru bila key belum ada.
 */
function saveSiteConfig(updates, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    checkPermission(session.username, 'canManageUsers'); // khusus ADMIN
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensurePengaturanSheet(ss);

    if (!Array.isArray(updates)) updates = [];

    // Petakan key -> nomor baris sheet (kolom A)
    const lastRow = sheet.getLastRow();
    const keyToRow = {};
    if (lastRow >= 2) {
      const keys = sheet.getRange(2, 1, lastRow - 1, 1).getValues();
      for (let i = 0; i < keys.length; i++) {
        const k = String(keys[i][0] || '').trim().toLowerCase();
        if (k && keyToRow[k] === undefined) keyToRow[k] = i + 2;
      }
    }

    updates.forEach(function (u) {
      const key = String(u.key || '').trim();
      if (!key) return;
      const label = String(u.label || '').trim();
      const value = u.value == null ? '' : String(u.value);
      const group = String(u.group || '').trim() || 'LAINNYA';
      const existing = keyToRow[key.toLowerCase()];
      if (existing) {
        // Update value (kolom C); label & group ikut diperbarui bila diisi
        sheet.getRange(existing, 3).setValue(value);
        if (label) sheet.getRange(existing, 2).setValue(label);
        if (group) sheet.getRange(existing, 4).setValue(group);
      } else {
        sheet.appendRow([key, label, value, group]);
        keyToRow[key.toLowerCase()] = sheet.getLastRow();
      }
    });

    return { success: true, message: "Pengaturan web berhasil disimpan!" };
  } catch (e) {
    console.error("saveSiteConfig error:", e);
    return { success: false, message: "Gagal menyimpan pengaturan: " + e.toString() };
  }
}

// Fungsi untuk mengambil semua data sekaligus untuk Dashboard
// sessionToken opsional: tanpa token valid, response disanitasi untuk publik.
function getAllDataForDashboard(sessionToken) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const session = verifySessionToken(sessionToken);
  const username = session ? session.username : '';
  const userRole = session ? getUserRole(username) : 'guest';
  const isStaff = userRole === 'admin' || userRole === 'staff';

  let biroJasaData = getSheetData(ss, "Biro Jasa");

  // Normalisasi alias header Biro Jasa agar frontend selalu dapat key stabil
  // (sheet lama memakai "No. Kendaraan"/"Progres"/"Masa Aktif"/"STNK").
  biroJasaData.forEach(function (item) {
    item.nomor_kendaraan = item.nomor_kendaraan || item.no_kendaraan || '';
    item.durasi = item.durasi || item.progres || item.status || '';
    item.aktif = item.aktif || item.masa_aktif || '';
    item.foto_stnk = item.foto_stnk || item.stnk || '';
  });

  // Filter data for user role - only show their own data based on username column (Kolom L)
  if (userRole === 'user' && username) {
    const inputUsername = String(username).trim().toLowerCase();
    biroJasaData = biroJasaData.filter(item => {
      const itemUsername = String(item.username || '').trim().toLowerCase();
      return itemUsername === inputUsername;
    });
  } else if (!session) {
    // Publik tanpa session: mask data sensitif Biro Jasa.
    biroJasaData.forEach(function (item) {
      ['nama', 'nama_pemilik'].forEach(function (k) {
        if (item[k]) item[k] = maskNama(item[k]);
      });
      ['nomor_kendaraan', 'no_kendaraan'].forEach(function (k) {
        if (item[k]) item[k] = maskPlat(item[k]);
      });
    });
  }

  let ordersData = getSheetData(ss, ensureOrdersSheet(ss).getName());
  if (!isStaff) {
    // Publik / role user: sembunyikan detail pemesan pada orders.
    ordersData.forEach(function (item) {
      if (item.nama_pemesan) item.nama_pemesan = maskNama(item.nama_pemesan);
      if (item.no_wa_pemesan) item.no_wa_pemesan = maskPhone(item.no_wa_pemesan);
    });
  }

  const itData = getSheetData(ss, "IT");
  const result = {
    desain: itData,
    it: itData,
    fashion: getSheetData(ss, "Fashion"),
    percetakan: getSheetData(ss, "Percetakan"),
    boutique: getSheetData(ss, "Boutique"),
    biroJasa: biroJasaData,
    surat: getSheetData(ss, "Surat"),
    orders: ordersData,
    pics: getAdminPics(ss),
    pengaturan: getPengaturanRows(ss)
  };

  // Sheet Users (termasuk hash password) hanya untuk admin.
  if (userRole === 'admin') {
    const usersData = getSheetData(ss, "Users");
    usersData.forEach(function (u) { delete u.password; });
    result.users = usersData;
  }

  return result;
}

/** Daftar PIC (is_pic == TRUE) untuk dropdown admin — menyertakan nama. */
function getAdminPics(ss) {
  const sheet = ss.getSheetByName("Users");
  if (!sheet) return [];
  const values = sheet.getDataRange().getValues();
  const pics = [];
  for (let i = 1; i < values.length; i++) {
    const row = values[i];
    const isPic = ['TRUE', '1', 'YES', 'Y', 'YA'].indexOf(String(row[8] || '').trim().toUpperCase()) !== -1;
    if (!isPic) continue;
    const picId = String(row[0] || '').trim();
    if (!picId) continue;
    pics.push({
      pic_id: picId,
      nama: String(row[2] || '').trim(),
      divisi: String(row[6] || '').trim(),
      no_wa: String(row[7] || '').trim()
    });
  }
  return pics;
}

const ORDERS_HEADERS = ['Timestamp', 'Order_ID', 'Divisi', 'PIC_ID', 'Nama_Pemesan', 'No_WA_Pemesan', 'Produk_Jasa', 'Varian', 'Qty', 'Total_Estimasi', 'Status_Order', 'Catatan'];

function ensureOrdersSheet(ss) {
  let sheet = ss.getSheetByName("Orders");
  if (!sheet) {
    sheet = ss.insertSheet("Orders");
    sheet.appendRow(ORDERS_HEADERS);
    sheet.getRange(1, 1, 1, ORDERS_HEADERS.length).setFontWeight("bold");
  }
  return sheet;
}

/** Tambah order manual dari admin (order WA langsung / input manual). */
function addOrderAdmin(orderData, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    checkPermission(session.username, 'canManageOrders');
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensureOrdersSheet(ss);
    sheet.appendRow([
      new Date(),
      orderData.order_id || ('ORD-' + Date.now().toString(36).toUpperCase()),
      orderData.divisi || '',
      orderData.pic_id || '',
      orderData.nama_pemesan || '',
      orderData.no_wa_pemesan || '',
      orderData.produk_jasa || '',
      orderData.varian || '',
      orderData.qty || '',
      orderData.total_estimasi || '',
      orderData.status_order || 'BARU',
      orderData.catatan || ''
    ]);
    return { success: true, message: 'Order berhasil ditambahkan.' };
  } catch (e) {
    return { success: false, message: e.toString() };
  }
}

function updateOrderAdmin(rowIndex, orderData, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    checkPermission(session.username, 'canManageOrders');
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensureOrdersSheet(ss);
    const row = parseInt(rowIndex);
    if (!Number.isInteger(row) || row < 2 || row > sheet.getLastRow()) {
      throw new Error('Nomor baris order tidak valid');
    }
    sheet.getRange(row, 2, 1, 11).setValues([[
      orderData.order_id || '',
      orderData.divisi || '',
      orderData.pic_id || '',
      orderData.nama_pemesan || '',
      orderData.no_wa_pemesan || '',
      orderData.produk_jasa || '',
      orderData.varian || '',
      orderData.qty || '',
      orderData.total_estimasi || '',
      orderData.status_order || 'BARU',
      orderData.catatan || ''
    ]]);
    return { success: true, message: 'Order berhasil diperbarui.' };
  } catch (e) {
    return { success: false, message: e.toString() };
  }
}

/** Update cepat status order saja (untuk dropdown inline). */
function updateOrderStatusAdmin(rowIndex, status, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    checkPermission(session.username, 'canManageOrders');
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensureOrdersSheet(ss);
    const row = parseInt(rowIndex);
    const allowed = ['BARU', 'DIPROSES', 'SELESAI', 'DIBATALKAN'];
    const st = String(status || '').toUpperCase();
    if (allowed.indexOf(st) === -1) throw new Error('Status tidak valid');
    if (!Number.isInteger(row) || row < 2 || row > sheet.getLastRow()) {
      throw new Error('Nomor baris order tidak valid');
    }
    sheet.getRange(row, 11).setValue(st); // Kolom K: Status_Order
    return { success: true, message: 'Status order → ' + st };
  } catch (e) {
    return { success: false, message: e.toString() };
  }
}

function deleteOrderAdmin(rowIndex, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    checkPermission(session.username, 'canManageOrders');
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensureOrdersSheet(ss);
    const row = parseInt(rowIndex);
    if (!Number.isInteger(row) || row < 2 || row > sheet.getLastRow()) {
      throw new Error('Nomor baris order tidak valid');
    }
    sheet.deleteRow(row);
    return { success: true, message: 'Order berhasil dihapus.' };
  } catch (e) {
    return { success: false, message: e.toString() };
  }
}

// Fungsi untuk memanggil & menyajikan file kuasa.html
function getKuasaHtml(nama, nomorUji, merkType, penerimaNama, penerimaNik, penerimaAlamat) {
  let html = HtmlService.createHtmlOutputFromFile('kuasa').getContent();
  
  // Penggantian aman menggunakan fungsi callback agar terhindar dari manipulasi regex ($&, $1)
  html = html.replace(
    '<span id="skNamaPemilik" class="font-bold text-slate-900">-</span>',
    () => '<span id="skNamaPemilik" class="font-bold text-slate-900">' + escapeHtml(nama || '-') + '</span>'
  );
  html = html.replace(
    '<span id="skNoUji" class="font-semibold text-slate-800">-</span>',
    () => '<span id="skNoUji" class="font-semibold text-slate-800">' + escapeHtml(nomorUji || '-') + '</span>'
  );
  html = html.replace(
    '<span id="skMerkType" class="font-semibold text-slate-800">-</span>',
    () => '<span id="skMerkType" class="font-semibold text-slate-800">' + escapeHtml(merkType || '-') + '</span>'
  );
  html = html.replace(
    '<span id="skTanggal"></span>',
    () => '<span id="skTanggal">' + Utilities.formatDate(new Date(), Session.getScriptTimeZone(), 'dd MMMM yyyy') + '</span>'
  );
  if (penerimaNama) {
    html = html.replace(
      '<span id="skPenerimaNama">MOHAMMAD SYAHRI</span>',
      () => '<span id="skPenerimaNama">' + escapeHtml(penerimaNama) + '</span>'
    );
  }
  if (penerimaNik) {
    html = html.replace(
      '<span id="skPenerimaNik">9203015308670001</span>',
      () => '<span id="skPenerimaNik">' + escapeHtml(penerimaNik) + '</span>'
    );
  }
  if (penerimaAlamat) {
    html = html.replace(
      '<span id="skPenerimaAlamat">Jl. Ky Syahlan 1 No. 7, Ds. Manyarejo, Kec. Manyar, Kab. Gresik</span>',
      () => '<span id="skPenerimaAlamat">' + escapeHtml(penerimaAlamat) + '</span>'
    );
  }
  return html;
}

// --- KWITANSI PEMBAYARAN ---
function getPicNamaById(picId) {
  try {
    const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName("Users");
    if (!sheet) return '';
    const values = sheet.getDataRange().getValues();
    const target = String(picId || '').trim().toLowerCase();
    for (let i = 1; i < values.length; i++) {
      if (String(values[i][0] || '').trim().toLowerCase() === target) {
        return String(values[i][2] || '').trim();
      }
    }
  } catch (e) { /* abaikan */ }
  return '';
}

function terbilang(n) {
  n = Math.round(Number(n) || 0);
  if (n === 0) return 'Nol';
  const satuan = ['', 'Satu', 'Dua', 'Tiga', 'Empat', 'Lima', 'Enam', 'Tujuh', 'Delapan', 'Sembilan', 'Sepuluh', 'Sebelas'];
  function konversi(x) {
    if (x < 12) return satuan[x];
    if (x < 20) return konversi(x - 10) + ' Belas';
    if (x < 100) {
      const rem = x % 10;
      return satuan[Math.floor(x / 10)] + ' Puluh' + (rem ? ' ' + satuan[rem] : '');
    }
    if (x < 200) return 'Seratus' + (x > 100 ? ' ' + konversi(x - 100) : '');
    if (x < 1000) {
      const rem = x % 100;
      return satuan[Math.floor(x / 100)] + ' Ratus' + (rem ? ' ' + konversi(rem) : '');
    }
    if (x < 2000) return 'Seribu' + (x > 1000 ? ' ' + konversi(x - 1000) : '');
    if (x < 1000000) {
      const rem = x % 1000;
      return konversi(Math.floor(x / 1000)) + ' Ribu' + (rem ? ' ' + konversi(rem) : '');
    }
    if (x < 1000000000) {
      const rem = x % 1000000;
      return konversi(Math.floor(x / 1000000)) + ' Juta' + (rem ? ' ' + konversi(rem) : '');
    }
    const rem = x % 1000000000;
    return konversi(Math.floor(x / 1000000000)) + ' Miliar' + (rem ? ' ' + konversi(rem) : '');
  }
  return konversi(n);
}

function getKwitansiHtml(orderJson) {
  const o = JSON.parse(orderJson || '{}');
  let html = HtmlService.createHtmlOutputFromFile('kwitansi').getContent();

  const rep = (id, val) => {
    const re = new RegExp('(<\\w+[^>]*\\bid="' + id + '"[^>]*>)[^<]*(<\\/\\w+>)');
    html = html.replace(re, (m, open, close) => open + val + close);
  };

  const tgl = o.tanggal ? new Date(o.tanggal) : new Date();
  const tglStr = Utilities.formatDate(isNaN(tgl) ? new Date() : tgl, Session.getScriptTimeZone(), 'dd MMMM yyyy');
  const tglShort = Utilities.formatDate(isNaN(tgl) ? new Date() : tgl, Session.getScriptTimeZone(), 'ddMMyyyy');

  rep('kwTanggal', escapeHtml(tglStr));

  const orderId = String(o.order_id || '-').replace(/[^A-Za-z0-9]/g, '');
  const suffix = orderId.slice(-4) || '0000';
  rep('kwNo', escapeHtml('KP/' + tglShort + '/' + suffix));

  rep('kwKepada', escapeHtml(String(o.nama_pemesan || '-').toUpperCase()));

  const picNama = getPicNamaById(o.pic_id) || 'Kirana Tanjung';
  rep('kwDari', escapeHtml('Kirana Tanjung atas nama ' + picNama));

  // Baris rincian pembayaran
  const total = Number(o.total_estimasi) || 0;
  const qty = Number(o.qty) || 1;
  const rincian = (String(o.produk_jasa || '-') + (o.varian ? ' — ' + o.varian : '') + ' (x' + qty + ')')
    + (o.catatan ? ' — ' + o.catatan : '');
  const fmtNum = (v) => String(Math.round(v)).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  const rowsHtml =
    '<tr><td class="ctr">1</td><td>' + escapeHtml(o.order_id || '-') + '</td>' +
    '<td>' + escapeHtml(rincian) + '</td>' +
    '<td class="num">' + escapeHtml(fmtNum(total)) + '</td></tr>';
  html = html.replace('<tbody id="kwRows"></tbody>', () => '<tbody id="kwRows">' + rowsHtml + '</tbody>');

  rep('kwTotalNum', escapeHtml(fmtNum(total)));
  rep('kwTerbilang', escapeHtml(terbilang(total) + ' Rupiah'));

  const lunas = String(o.status_order || '').toUpperCase() === 'SELESAI';
  if (lunas) {
    html = html.replace('<div class="kw-lunas" id="kwLunas" style="display:none">LUNAS</div>',
      '<div class="kw-lunas" id="kwLunas">LUNAS</div>');
  }
  const ket = lunas
    ? 'Pembayaran telah diterima lunas dan sah.'
    : 'Pembayaran diterima — Status: ' + escapeHtml(String(o.status_order || '-')) + (o.catatan ? ' | ' + escapeHtml(o.catatan) : '');
  rep('kwKeterangan', ket);

  rep('kwPenerimaNama', escapeHtml(String(o.nama_pemesan || '-')));
  rep('kwTanggalTtd', escapeHtml(tglStr));
  rep('kwPenyerahSub', escapeHtml('(atas nama ' + picNama + ')'));

  return html;
}

function escapeHtml(value) {
  return String(value).replace(/[&<>'"]/g, function(character) {
    return ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#39;', '"': '&quot;' })[character];
  });
}

// --- Role-Based Access Control (Backend) ---
function getUserRole(username) {
  try {
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const userSheet = ss.getSheetByName("Users");
    if (!userSheet) return 'user'; // Default role

    const userData = userSheet.getDataRange().getValues();
    const inputUsername = String(username || '').trim().toLowerCase();

    for (let i = 1; i < userData.length; i++) {
      const dbUsername = String(userData[i][0]).trim().toLowerCase();
      if (dbUsername === inputUsername) {
        return String(userData[i][5] || 'user').trim().toLowerCase(); // Role di kolom 6 (index 5)
      }
    }

    return 'user'; // Default jika user tidak ditemukan
  } catch (e) {
    console.error("Error getting user role:", e);
    return 'user';
  }
}

function hasPermission(role, permission) {
  const normalizedRole = String(role || 'user').trim().toLowerCase();
  const ROLE_PERMISSIONS = {
    admin: {
      canViewAnalytics: true,
      canExportData: true,
      canImportData: true,
      canBroadcastWA: true,
      canEditDesain: true,
      canEditPrint: true,
      canEditBoutique: true,
      canEditFashion: true,
      canEditJasa: true,
      canDeleteData: true,
      canManageUsers: true,
      canManageOrders: true
    },
    staff: {
      canViewAnalytics: true,
      canExportData: true,
      canImportData: false,
      canBroadcastWA: true,
      canEditDesain: true,
      canEditPrint: true,
      canEditBoutique: true,
      canEditFashion: true,
      canEditJasa: true,
      canDeleteData: false,
      canManageUsers: false,
      canManageOrders: true
    },
    user: {
      canViewAnalytics: false,
      canExportData: false,
      canImportData: false,
      canBroadcastWA: false,
      canEditDesain: false,
      canEditPrint: false,
      canEditBoutique: false,
      canEditFashion: false,
      canEditJasa: false,
      canDeleteData: false,
      canManageUsers: false,
      canManageOrders: false
    }
  };

  return ROLE_PERMISSIONS[normalizedRole]?.[permission] || false;
}

function checkPermission(username, permission) {
  const role = getUserRole(username);
  if (!hasPermission(role, permission)) {
    throw new Error(`Permission denied. Role '${role}' does not have permission '${permission}'.`);
  }
  return true;
}

// ============================================================
// MARKETPLACE HYBRID — Natala Studio (publik, single fetch)
// ============================================================

/**
 * Mengambil seluruh katalog marketplace + daftar PIC dalam satu eksekusi.
 * Data sensitif (password, NIK, alamat, role) TIDAK pernah dikirim ke publik.
 * Data Biro Jasa di-mask server-side (nama & nomor kendaraan).
 */
function getMarketplaceData() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const pics = getPublicPics(ss);

  return {
    pics: pics,
    katalog: {
      desain: getSheetDesain(ss),
      boutique: getSheetBoutique(ss),
      fashion: getSheetFashion(ss),
      percetakan: getSheetPercetakan(ss),
      surat: getSheetSurat(ss)
    },
    trackingBiroJasa: getMaskedBiroJasa(ss, pics),
    siteConfig: getSiteConfigMap(ss)
  };
}

/**
 * Daftar PIC publik untuk marketplace (is_pic == TRUE).
 * Hanya field aman yang diekspos: pic_id (username), nama, divisi, no_wa,
 * tipe_transaksi. Kolom Users: 0=username, 2=nama, 6=divisi, 7=no_wa,
 * 8=is_pic, 9=tipe_transaksi — tidak ada password/role/NIK/alamat.
 */
function getPublicPICList(ss) {
  const sheet = ss.getSheetByName("Users");
  if (!sheet) return [];
  const values = sheet.getDataRange().getValues();
  const pics = [];
  for (let i = 1; i < values.length; i++) {
    const row = values[i];
    const isPic = ['TRUE', '1', 'YES', 'Y', 'YA'].indexOf(String(row[8] || '').trim().toUpperCase()) !== -1;
    if (!isPic) continue; // Kolom I: is_pic
    const picId = String(row[0] || '').trim();
    if (!picId) continue;
    pics.push({
      pic_id: picId,
      nama: String(row[2] || '').trim(),
      divisi: String(row[6] || '').trim(), // Kolom G: divisi
      no_wa: String(row[7] || '').trim(),  // Kolom H: no_wa
      tipe_transaksi: String(row[9] || '').trim() // Kolom J: tipe_transaksi
    });
  }

  // Pastikan akun 'sahri' (Biro Jasa) tetap tersedia untuk routing WA,
  // meskipun is_pic belum TRUE. Jika tidak ada no_wa, fallback ke PIC pertama (Faris).
  const sahriPic = pics.find(p => p.pic_id.toLowerCase() === 'sahri');
  if (!sahriPic) {
    const fallbackWa = pics[0] ? pics[0].no_wa : '';
    const target = values.slice(1).find(r => String(r[0] || '').trim().toLowerCase() === 'sahri');
    if (target) {
      pics.push({
        pic_id: 'sahri',
        nama: String(target[2] || '').trim(),
        divisi: 'Biro Jasa',
        no_wa: String(target[7] || '').trim() || fallbackWa,
        tipe_transaksi: ''
      });
    }
  }

  return pics;
}

/** Alias lama — delegasikan ke getPublicPICList. */
function getPublicPics(ss) {
  return getPublicPICList(ss);
}

function getBiroJasaSheet(ss) {
  return ss.getSheetByName("Biro Jasa") || ss.getSheetByName("Biro jasa");
}

/** Katalog IT & Web (dulu sheet "Desain", kini tab "IT"). */
function getSheetDesain(ss) {
  let idx = 0;
  return getSheetData(ss, "IT").filter(function (d) {
    return String(d.status || '').toUpperCase() !== 'DITOLAK';
  }).map(function (d) {
    return {
      id: 'desain_' + (++idx),
      divisi: 'desain',
      sheet: 'IT',
      row_index: d.row_index,
      judul: d.nama || '',
      kategori: d.tag || 'WEBDESIGN',
      deskripsi: d.deskripsi || '',
      harga: d.harga || '',
      diskon: diskonPct(d.diskon),
      harga_final: hargaFinal(parseNum(d.harga), diskonPct(d.diskon)),
      min_order: '1 Project',
      gambar: d.linkgambar || '',
      status: String(d.status || 'ON PROCESS').toUpperCase(),
      pic_id: String(d.pic_id || '').trim().toLowerCase() || 'faris',
      tipe_order: String(d.tipe_order || '').trim().toLowerCase() || 'quote',
      varian: d.varian || '',
      layanan: '',
      whatsapp: d.whatsapp || '',
      shopee_url: d.shopee_url || '',
      wa_url: d.wa_url || ''
    };
  });
}

/** Katalog Boutique (Konveksi — Zain & Fashion Ready — Nia). */
function getSheetBoutique(ss) {
  let idx = 0;
  return getSheetData(ss, "Boutique").filter(function (b) {
    return String(b.status || 'AKTIF').toUpperCase() !== 'DITOLAK';
  }).map(function (b) {
    const status = String(b.status || 'AKTIF').toUpperCase();
    const kategori = String(b.kategori || 'BOUTIQUE').toUpperCase();
    return {
      id: 'boutique_' + (++idx),
      divisi: 'boutique',
      sheet: 'Boutique',
      row_index: b.row_index,
      judul: b.judul || '',
      kategori: kategori,
      deskripsi: b.deskripsi || '',
      harga: b.harga || '',
      diskon: diskonPct(b.diskon),
      harga_final: hargaFinal(parseNum(b.harga), diskonPct(b.diskon)),
      min_order: b.min_order || '1 Pcs',
      gambar: b.gambar_url || '',
      status: status,
      pic_id: String(b.pic_id || '').trim().toLowerCase() ||
        (kategori === 'KONVEKSI' ? 'zain' : 'nia'),
      tipe_order: String(b.tipe_order || '').trim().toLowerCase() ||
        (status === 'PRE-ORDER' || status === 'PREORDER' ? 'preorder' : 'direct'),
      varian: b.varian || '',
      layanan: '',
      shopee_url: b.shopee_url || '',
      wa_url: b.wa_url || ''
    };
  });
}

/** Katalog Fashion Ready (sheet "Fashion" A–K, PIC Nia, support Shopee). */
function getSheetFashion(ss) {
  let idx = 0;
  const sheet = ss.getSheetByName("Fashion");
  if (!sheet) return [];
  return getSheetData(ss, "Fashion").filter(function (f) {
    return String(f.status || '').toUpperCase() !== 'DITOLAK';
  }).map(function (f) {
    const status = String(f.status || 'READY').toUpperCase();
    return {
      id: 'fashion_' + (++idx),
      divisi: 'fashion',
      sheet: 'Fashion',
      row_index: f.row_index,
      judul: f.judul || '',
      kategori: f.kategori || 'FASHION',
      deskripsi: f.deskripsi || '',
      harga: f.harga || '',
      diskon: diskonPct(f.diskon),
      harga_final: hargaFinal(parseNum(f.harga), diskonPct(f.diskon)),
      stok: f.stok || '',
      min_order: '1 Pcs',
      gambar: f.gambar_url || '',
      status: status,
      pic_id: String(f.pic_id || '').trim().toLowerCase() || 'nia',
      tipe_order: String(f.tipe_order || '').trim().toLowerCase() || 'direct',
      varian: f.varian || '',
      shopee_url: f.shopee_url || '',
      wa_url: f.wa_url || '',
      layanan: ''
    };
  });
}

/** Katalog Percetakan (Desain & Cetak — PIC Adi). */
function getSheetPercetakan(ss) {
  let idx = 0;
  return getSheetData(ss, "Percetakan").filter(function (p) {
    return String(p.status || '').toUpperCase() !== 'DITOLAK';
  }).map(function (p) {
    const status = String(p.status || '').toUpperCase();
    return {
      id: 'percetakan_' + (++idx),
      divisi: 'percetakan',
      sheet: 'Percetakan',
      row_index: p.row_index,
      judul: p.deskripsi || '',
      kategori: 'PERCETAKAN',
      deskripsi: p.keterangan || '',
      harga: p.harga || '',
      diskon: diskonPct(p.diskon),
      harga_final: hargaFinal(parseNum(p.harga), diskonPct(p.diskon)),
      min_order: p.min_order || '1 Pcs',
      gambar: p.ikon || '',
      status: status || 'READY',
      pic_id: String(p.pic_id || '').trim().toLowerCase() || 'adi',
      tipe_order: String(p.tipe_order || '').trim().toLowerCase() || 'direct',
      varian: p.varian || '',
      layanan: '',
      whatsapp: p.whatsapp || '',
      shopee_url: p.shopee_url || '',
      wa_url: p.wa_url || ''
    };
  });
}

/** Katalog Layanan Biro Jasa dari sheet "Surat" (A–I). */
function getSheetSurat(ss) {
  let idx = 0;
  const sheet = ss.getSheetByName("Surat");
  if (!sheet) return [];
  return getSheetData(ss, "Surat").filter(function (s) {
    return String(s.status || '').toUpperCase() !== 'DITOLAK';
  }).map(function (s) {
    const status = String(s.status || 'LAYANAN').toUpperCase();
    return {
      id: 'surat_' + (++idx),
      divisi: 'jasa',
      sheet: 'Surat',
      row_index: s.row_index,
      judul: s.judul || '',
      kategori: s.kategori || 'BIRO JASA',
      deskripsi: s.deskripsi || '',
      harga: s.harga || '',
      diskon: diskonPct(s.diskon),
      harga_final: hargaFinal(parseNum(s.harga), diskonPct(s.diskon)),
      estimasi: s.estimasi || '',
      min_order: s.estimasi || '',
      gambar: s.gambar_url || '',
      status: status,
      pic_id: String(s.pic_id || '').trim().toLowerCase() || 'sahri',
      tipe_order: String(s.tipe_order || '').trim().toLowerCase() || 'quote',
      varian: '',
      layanan: s.judul || ''
    };
  });
}

/**
 * Data Biro Jasa untuk Lacak Berkas SAJA — sudah di-mask.
 * JANGAN gunakan untuk kartu katalog.
 */
function getMaskedBiroJasa(ss, pics) {
  const biroSheet = getBiroJasaSheet(ss);
  if (!biroSheet) return [];
  // Daftar pic_id yang valid dari tab Users (is_pic == TRUE)
  const validPics = {};
  (pics || []).forEach(function (p) {
    validPics[String(p.pic_id || '').toLowerCase()] = true;
  });
  const hasPics = Object.keys(validPics).length > 0;
  const items = [];
  let idx = 0;
  getSheetData(ss, biroSheet.getName()).forEach(function (j) {
    const status = String(j.durasi || j.status || 'ON PROCESS').toUpperCase();
    if (status === 'DITOLAK') return;
    // username (kolom L) yang bukan PIC aktif (mis. 'bot', 'sahri') → fallback 'faris'
    let picId = String(j.pic_id || j.username || '').trim().toLowerCase();
    if (!picId || (hasPics && !validPics[picId])) picId = 'faris';
    items.push({
      id: 'birojasa_' + (++idx),
      divisi: 'birojasa',
      sheet: biroSheet.getName(),
      row_index: j.row_index,
      judul: j.layanan || 'BIRO JASA',
      kategori: 'BIRO JASA',
      deskripsi: j.deskripsi || '',
      status: status,
      pic_id: picId,
      tipe_order: String(j.tipe || j.tipe_order || '').trim().toLowerCase() || 'quote',
      layanan: j.layanan || '',
      nomor_kendaraan: maskPlat(j.nomor_kendaraan || j.no_kendaraan || ''),
      nama_pemilik: maskNama(j.nama || j.nama_pemilik || ''),
      merek: j.merek || '',
      type: j.type || ''
    });
  });
  // Terbaru di atas (row_index terbesar dulu)
  items.sort(function (a, b) { return (b.row_index || 0) - (a.row_index || 0); });
  return items;
}

/** Masking nama: 3 huruf pertama + **** */
function maskNama(value) {
  const s = String(value || '').trim();
  if (!s) return '';
  return s.substring(0, 3) + '****';
}

/** Masking nomor kendaraan: pertahankan awal & akhir, tengah diganti '*'. */
function maskPlat(value) {
  const s = String(value || '').trim();
  if (!s) return '';
  if (s.length <= 6) return s.charAt(0) + '**' + s.charAt(s.length - 1);
  const head = s.substring(0, Math.min(4, s.length - 4));
  const tail = s.substring(s.length - Math.min(3, s.length - head.length - 2));
  const midLen = Math.max(2, s.length - head.length - tail.length);
  return head + '*'.repeat(midLen) + tail;
}

/** Masking nomor telepon/WA: pertahankan 3 digit awal & 2 akhir. */
function maskPhone(value) {
  const s = String(value || '').trim();
  if (!s) return '';
  if (s.length <= 5) return '***';
  return s.substring(0, 3) + '****' + s.substring(s.length - 2);
}

/**
 * Mencatat order ke tab Orders (Master Order semua divisi).
 * Dibuat otomatis bila belum ada.
 */
function logOrderToSheet(orderData) {
  try {
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const sheet = ensureOrdersSheet(ss);
    sheet.appendRow([
      new Date(),
      orderData.order_id || '',
      orderData.divisi || '',
      orderData.pic_id || '',
      orderData.nama_pemesan || orderData.nama || '',
      orderData.no_wa_pemesan || orderData.no_hp || '',
      orderData.produk_jasa || orderData.detail_item || '',
      orderData.varian || '',
      orderData.qty || '',
      orderData.total_estimasi || orderData.estimasi_total || '',
      orderData.status_order || 'BARU',
      orderData.catatan || ''
    ]);
    return { success: true };
  } catch (e) {
    console.error("logOrderToSheet error:", e);
    return { success: false, message: e.toString() };
  }
}

// --- Fungsi Import Data dari CSV ---
function importDataFromCSV(category, importData, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    const username = session.username;
    // Validate permission - only admin can import
    checkPermission(username, 'canImportData');

    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const resolvedCategory = canonicalSheetName(category);
    let sheetName = '';

    if (resolvedCategory === 'IT') sheetName = 'IT';
    else if (resolvedCategory === 'Percetakan') sheetName = 'Percetakan';
    else if (resolvedCategory === 'Boutique') sheetName = 'Boutique';
    else if (resolvedCategory === 'Fashion') sheetName = 'Fashion';
    else if (resolvedCategory === 'Biro Jasa' || resolvedCategory === 'Biro jasa') sheetName = resolvedCategory;
    else if (resolvedCategory === 'Surat') sheetName = 'Surat';
    else return { success: false, message: 'Kategori tidak valid' };

    const sheet = ss.getSheetByName(sheetName);
    if (!sheet) return { success: false, message: 'Sheet tidak ditemukan: ' + sheetName };

    // Map CSV headers to sheet columns
    const headerMap = {
      'IT': {
        'Project': 'nama',
        'Tag': 'tag',
        'Deskripsi': 'deskripsi',
        'Status': 'status',
        'WhatsApp': 'whatsapp'
      },
      'Percetakan': {
        'Produk': 'deskripsi',
        'Harga': 'harga',
        'Min. Order': 'min_order',
        'Ikon': 'ikon',
        'Status': 'status',
        'Keterangan': 'keterangan',
        'WhatsApp': 'whatsapp'
      },
      'Boutique': {
        'Judul': 'judul',
        'Kategori': 'kategori',
        'Deskripsi': 'deskripsi',
        'Harga': 'harga',
        'Min. Order': 'min_order',
        'Status': 'status',
        'Gambar URL': 'gambar_url'
      },
      'Fashion': {
        'Judul': 'judul',
        'Kategori': 'kategori',
        'Deskripsi': 'deskripsi',
        'Harga': 'harga',
        'Stok': 'stok',
        'Gambar URL': 'gambar_url',
        'Status': 'status',
        'PIC ID': 'pic_id',
        'Tipe Order': 'tipe_order',
        'Varian': 'varian',
        'Shopee URL': 'shopee_url'
      },
      'Biro Jasa': {
        'Layanan': 'layanan',
        'Nama': 'nama',
        'Merek': 'merek',
        'Type': 'type',
        'No. Kendaraan': 'nomor_kendaraan',
        'Deskripsi': 'deskripsi',
        'Progres': 'durasi',
        'Masa Aktif': 'aktif',
        'Status': 'status',
        'STNK': 'foto_stnk',
        'WhatsApp': 'whatsapp',
        'Username': 'username'
      },
      'Surat': {
        'Layanan': 'judul',
        'Kategori': 'kategori',
        'Deskripsi': 'deskripsi',
        'Harga': 'harga',
        'Estimasi': 'estimasi',
        'Gambar URL': 'gambar_url',
        'Status': 'status',
        'PIC ID': 'pic_id',
        'Tipe Order': 'tipe_order'
      }
    };

    const map = headerMap[sheetName];
    const timestamp = new Date();
    let successCount = 0;
    let errorCount = 0;

    importData.forEach(row => {
      try {
        let rowData = [];

        if (sheetName === 'IT') {
          rowData = [
            timestamp,
            row['Project'] || '',
            row['Deskripsi'] || '',
            '', // linkgambar (default empty)
            row['Tag'] || '',
            row['WhatsApp'] || '',
            row['Status'] || 'ON PROCESS'
          ];
        } else if (sheetName === 'Fashion') {
          rowData = [
            row['Judul'] || '',
            row['Kategori'] || 'FASHION',
            row['Deskripsi'] || '',
            row['Harga'] || '',
            row['Stok'] || '',
            row['Gambar URL'] || '',
            row['Status'] || 'Ready',
            row['PIC ID'] || row['Pic ID'] || row['pic_id'] || 'nia',
            row['Tipe Order'] || row['Tipe_order'] || row['tipe_order'] || 'direct',
            row['Varian'] || '',
            row['Shopee URL'] || row['shopee_url'] || ''
          ];
        } else if (sheetName === 'Percetakan') {
          rowData = [
            timestamp,
            row['Produk'] || '',
            row['Harga'] || '',
            row['Ikon'] || '',
            row['WhatsApp'] || '',
            row['Status'] || 'ON PROCESS',
            row['Keterangan'] || '',
            row['Min. Order'] || '1 Pcs'
          ];
        } else if (sheetName === 'Boutique') {
          rowData = [
            row['Judul'] || '',
            row['Kategori'] || 'BOUTIQUE',
            row['Deskripsi'] || '',
            row['Harga'] || '',
            row['Min. Order'] || '1 Pcs',
            row['Gambar URL'] || '',
            row['Status'] || 'AKTIF',
            row['PIC ID'] || row['Pic ID'] || row['pic_id'] || '',
            row['Tipe Order'] || row['Tipe_order'] || row['tipe_order'] || '',
            row['Varian'] || ''
          ];
        } else if (sheetName === 'Biro Jasa' || sheetName === 'Biro jasa') {
          rowData = [
            timestamp,
            row['Layanan'] || '',
            row['Nama'] || '',
            row['Merek'] || '',
            row['Type'] || '',
            row['No. Kendaraan'] || '',
            row['Deskripsi'] || '',
            row['Progres'] || 'Proses',
            row['WhatsApp'] || '',
            row['Masa Aktif'] || '',
            row['STNK'] || '',
            row['Username'] || username // Use the logged-in username
          ];
        } else if (sheetName === 'Surat') {
          rowData = [
            row['Layanan'] || row['Judul'] || '',
            row['Kategori'] || 'BIRO JASA',
            row['Deskripsi'] || '',
            row['Harga'] || '',
            row['Estimasi'] || '',
            row['Gambar URL'] || row['gambar_url'] || '',
            row['Status'] || 'LAYANAN',
            row['PIC ID'] || row['Pic ID'] || row['pic_id'] || 'sahri',
            row['Tipe Order'] || row['Tipe_order'] || row['tipe_order'] || 'quote'
          ];
        }

        sheet.appendRow(rowData);
        successCount++;
      } catch (e) {
        console.error('Error importing row:', e);
        errorCount++;
      }
    });

    const message = errorCount > 0
      ? `${successCount} data berhasil diimport, ${errorCount} gagal ke ${sheetName}`
      : `${successCount} data berhasil diimport ke ${sheetName}`;

    return { success: true, message: message };
  } catch (e) {
    console.error('Import error:', e);
    return { success: false, message: 'Gagal import: ' + e.toString() };
  }
}

// --- Fungsi Update Role User ---
function updateUserRole(username, newRole, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    // Validate permission - only admin can manage users
    checkPermission(session.username, 'canManageUsers');

    // Prevent admin from changing their own role
    if (username.toLowerCase() === session.username.toLowerCase()) {
      return { success: false, message: "Anda tidak dapat mengubah role sendiri." };
    }

    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const userSheet = ss.getSheetByName("Users");
    if (!userSheet) return { success: false, message: "Sheet Users tidak ditemukan." };

    const userData = userSheet.getDataRange().getValues();
    let rowIndex = -1;

    for (let i = 1; i < userData.length; i++) {
      const dbUsername = String(userData[i][0]).trim().toLowerCase();
      if (dbUsername === username.toLowerCase()) {
        rowIndex = i + 1; // Row index di sheet (1-based)
        break;
      }
    }

    if (rowIndex === -1) {
      return { success: false, message: "User tidak ditemukan." };
    }

    // Update role di kolom 6 (index 5)
    userSheet.getRange(rowIndex, 6).setValue(newRole);

    return { success: true, message: "Role user berhasil diperbarui." };
  } catch (e) {
    console.error("Update role error:", e);
    return { success: false, message: "Gagal update role: " + e.toString() };
  }
}

// --- Fungsi WhatsApp Broadcast ---
function sendWABroadcast(messages, sessionToken) {
  try {
    const session = requireSession(sessionToken);
    // Validate permission - admin and staff can broadcast
    checkPermission(session.username, 'canBroadcastWA');

    // Konfigurasi WhatsApp Business API (Meta) dibaca dari Script Properties:
    //   WA_ACCESS_TOKEN   — token dari Meta Business Suite > WhatsApp > API Setup
    //   WA_PHONE_NUMBER_ID — Phone Number ID pengirim
    //   WA_API_VERSION    — opsional, default 'v18.0'
    const props = PropertiesService.getScriptProperties();
    const ACCESS_TOKEN = props.getProperty('WA_ACCESS_TOKEN');
    const PHONE_NUMBER_ID = props.getProperty('WA_PHONE_NUMBER_ID');
    const API_VERSION = props.getProperty('WA_API_VERSION') || 'v18.0';

    if (!ACCESS_TOKEN || !PHONE_NUMBER_ID) {
      return {
        success: false,
        message: 'WhatsApp Business API belum dikonfigurasi. Isi Script Properties: WA_ACCESS_TOKEN & WA_PHONE_NUMBER_ID.',
        results: []
      };
    }

    let successCount = 0;
    let failCount = 0;
    const results = [];

    messages.forEach((msg, index) => {
      try {
        // Format nomor WhatsApp dari sheet (8xxx) ke format internasional (628xxx)
        let phone = msg.phone.toString().trim();

        // Hapus semua karakter non-digit
        phone = phone.replace(/\D/g, '');

        // Konversi format:
        // 8xxx -> 628xxx
        // 08xxx -> 628xxx
        // 628xxx -> 628xxx (sudah benar)
        if (phone.startsWith('8')) {
          phone = '62' + phone;
        } else if (phone.startsWith('08')) {
          phone = '62' + phone.substring(1);
        } else if (phone.startsWith('0')) {
          phone = '62' + phone.substring(1);
        }

        // Pastikan format 62xxx
        if (!phone.startsWith('62')) {
          phone = '62' + phone;
        }

        // Payload untuk WhatsApp Business API
        const payload = {
          messaging_product: 'whatsapp',
          to: phone,
          type: 'text',
          text: {
            body: msg.message
          }
        };

        const apiUrl = `https://graph.facebook.com/${API_VERSION}/${PHONE_NUMBER_ID}/messages`;

        const response = UrlFetchApp.fetch(apiUrl, {
          method: 'post',
          contentType: 'application/json',
          payload: JSON.stringify(payload),
          headers: {
            'Authorization': `Bearer ${ACCESS_TOKEN}`
          },
          muteHttpExceptions: true
        });

        const responseCode = response.getResponseCode();
        const responseBody = response.getContentText();

        if (responseCode === 200 || responseCode === 201) {
          const result = JSON.parse(responseBody);
          successCount++;
          results.push({
            phone: phone,
            status: 'success',
            messageId: result.messages?.[0]?.id || 'N/A'
          });
        } else {
          failCount++;
          let errorMessage = 'Unknown error';
          try {
            const errorData = JSON.parse(responseBody);
            errorMessage = errorData.error?.message || responseBody;
          } catch (e) {
            errorMessage = responseBody;
          }
          results.push({
            phone: phone,
            status: 'failed',
            error: errorMessage,
            responseCode: responseCode
          });
          console.error(`Failed to send to ${phone}: ${errorMessage}`);
        }

      } catch (e) {
        console.error(`Error sending to ${msg.phone}:`, e);
        failCount++;
        results.push({
          phone: msg.phone,
          status: 'error',
          error: e.toString()
        });
      }

      // Rate limiting: tunggu 1 detik antar pesan untuk menghindari rate limit
      // WhatsApp Business API limit: ~50 messages per second untuk production
      Utilities.sleep(1000);
    });

    return {
      success: true,
      message: `Broadcast selesai: ${successCount} berhasil, ${failCount} gagal`,
      results: results
    };
  } catch (e) {
    console.error('Broadcast error:', e);
    return {
      success: false,
      message: 'Gagal broadcast: ' + e.toString(),
      results: []
    };
  }
}