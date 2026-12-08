import 'package:package_info_plus/package_info_plus.dart';

class AppConfig {
  static String appVersion = '1.2.3';

  static const String updateApiUrl =
      'https://api.github.com/repos/BotHunting/kirana-tanjung/releases/latest';

  static const String databaseUrl =
      'https://script.google.com/macros/s/AKfycbxoxyoKhDZJoVUGS5C4CgJ91w3QMAuYDrCa6InPsJ1swQOvPA4bwbuzxTTPSjW23g-k/exec';

  // ============================================================
  // SITE CONFIG (sheet "Pengaturan" -> key/value, fallback aman)
  // ============================================================
  static Map<String, String> siteConfig = const {};

  /// Parse baris sheet Pengaturan [{key,label,value,group}] menjadi map key->value.
  static void applySiteConfigRows(List<dynamic>? rows) {
    final map = <String, String>{};
    for (final row in rows ?? const []) {
      if (row is! Map) continue;
      final key = (row['key'] ?? '').toString().trim();
      if (key.isEmpty) continue;
      map[key] = (row['value'] ?? '').toString();
    }
    siteConfig = map;
  }

  /// Ambil nilai config; fallback ke [fallback] bila key kosong/belum ada.
  static String siteValue(String key, [String fallback = '']) {
    final v = siteConfig[key]?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  static bool siteFlag(String key, {bool fallback = true}) {
    final v = siteValue(key, fallback ? 'true' : 'false').toLowerCase();
    return !['false', '0', 'tidak', 'no'].contains(v);
  }

  // ============================================================
  // HARGA, DISKON & STATUS KATALOG
  // ============================================================

  /// Parse angka format Indonesia ("150.000" / "150,5" / "Rp 150.000") -> int.
  static int parseHarga(dynamic value) {
    var s = (value ?? '').toString().replaceAll(RegExp(r'[^\d,.\-]'), '');
    if (s.isEmpty) return 0;
    if (s.contains(',') && s.contains('.')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else if (s.contains(',')) {
      s = s.replaceAll(',', '.');
    } else {
      s = s.replaceAll('.', '');
    }
    return double.tryParse(s)?.round() ?? 0;
  }

  /// Diskon persen 0-100 ("10" atau "10%").
  static int diskonPct(dynamic value) {
    final n = parseHarga(value);
    if (n <= 0) return 0;
    return n > 100 ? 100 : n;
  }

  /// Harga final setelah diskon (sesuai logika backend Code.js).
  static int hargaAkhir(dynamic harga, dynamic diskon) {
    final h = parseHarga(harga);
    final d = diskonPct(diskon);
    return d > 0 ? (h - (h * d / 100)).round() : h;
  }

  static bool isHttpUrl(dynamic value) {
    final s = (value ?? '').toString().trim();
    return s.startsWith('http://') || s.startsWith('https://');
  }

  /// Status yang secara eksplisit berarti stok habis.
  /// Status lain (READY, AKTIF, PRE-ORDER, TERSEDIA, SIAP KIRIM, kosong, dst)
  /// dinormalisasi menjadi 'Tersedia'.
  static const Set<String> _habisStatus = {
    'HABIS',
    'STOK HABIS',
    'OUT OF STOCK',
    'KOSONG',
    'SOLD OUT',
  };

  /// Deteksi item divisi Konveksi/Boutique atau pre-order produksi
  /// (kategori mengandung konveksi/boutique/pre-order, `tipe_order` pre-order,
  /// atau ada `min_order` yang menandakan produksi/pesanan khusus).
  static bool isKonveksiItem(Map<String, dynamic>? item) {
    if (item == null) return false;
    final kategori = (item['kategori'] ?? '').toString().toUpperCase();
    if (kategori.contains('KONVEKSI') ||
        kategori.contains('BOUTIQUE') ||
        kategori.contains('PRE-ORDER') ||
        kategori.contains('PRE ORDER')) {
      return true;
    }
    final tipeOrder = (item['tipe_order'] ?? '').toString().toUpperCase();
    if (tipeOrder.contains('PRE')) return true;
    final minOrder = (item['min_order'] ?? '').toString().trim();
    if (minOrder.isNotEmpty && minOrder != '0' && minOrder != '-') return true;
    return false;
  }

  /// True bila `stok`/`kuota` terisi angka <= 0 (bukan teks seperti "Ready").
  static bool _stokNonPositif(Map<String, dynamic>? item) {
    if (item == null) return false;
    for (final key in const ['stok', 'kuota', 'stok_kuota']) {
      final raw = (item[key] ?? '').toString().trim();
      if (raw.isEmpty || !RegExp(r'\d').hasMatch(raw)) continue;
      if (parseHarga(raw) <= 0) return true;
    }
    return false;
  }

  /// Normalisasi status stok/ketersediaan -> 'Tersedia' | 'Habis' | ''.
  ///
  /// [item] opsional: bila diisi, dipakai untuk mendeteksi item Konveksi /
  /// pre-order (default 'Tersedia' kecuali eksplisit habis) dan stok <= 0.
  static String stockStatus(dynamic status, [Map<String, dynamic>? item]) {
    final s = (status ?? '').toString().trim().toUpperCase();
    if (_habisStatus.contains(s)) return 'Habis';
    if (_stokNonPositif(item) && !isKonveksiItem(item)) return 'Habis';
    if (s.isEmpty) {
      // Item konveksi/pre-order atau katalog yang memang dikirim dengan item
      // dianggap tersedia; tanpa konteks item, pertahankan perilaku lama.
      return item != null ? 'Tersedia' : '';
    }
    // READY, SIAP KIRIM, PRE-ORDER, TERSEDIA, AKTIF, dll -> Tersedia.
    return 'Tersedia';
  }

  /// Opsi chip varian ukuran umum untuk form admin.
  static const List<String> varianOptions = [
    'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL',
    'All Size', 'Custom Size',
    '35', '36', '37', '38', '39', '40', '41', '42', '43', '44',
  ];

  // Daftar Kontak WhatsApp Resmi Per Kategori
  static const String waDesainSistem = '6281290320438'; // Desain & Web System
  static const String waPercetakan = '6281233223830'; // Layanan Percetakan
  static const String waBoutique = '6281938929455'; // Boutique & Konveksi
  static const String waFashion = '6281938929455'; // Fashion Ready (PIC Nia)
  static const String waBiroJasa = '6281290320438'; // Biro Jasa Transportasi

  // Helper Pembuat Link WA
  static Uri getWaUrl(String targetNumber, String message) {
    final encodedText = Uri.encodeComponent(message);
    return Uri.parse('https://wa.me/$targetNumber?text=$encodedText');
  }

  static const String materaiUrl =
      'https://raw.githubusercontent.com/BotHunting/kirana-tanjung/refs/heads/main/www/materai.png';

  static const String logoUrl =
      'https://raw.githubusercontent.com/BotHunting/kirana-tanjung/refs/heads/main/www/Kirana.png';

  // Data Base64 Tanda Tangan
  static const String signatureBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAGQAAAAyCAYAAACqJ6iOAAAABmJLR0QA/wD/AP+gvaeTAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAB3RJTUUH5QgKDA4Zix5WFAAAABl0RVh0Q29tbWVudABDcmVhdGVkIHdpdGggR0lNUOdlbmQAAAAASUVORK5CYII=';

  // Data Base64 Stempel (Placeholder)
  static const String stampBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAABmJLR0QA/wD/AP+gvaeTAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAB3RJTUUH5QgKDA8dJz9F4AAAABl0RVh0Q29tbWVudABDcmVhdGVkIHdpdGggR0lNUOdlbmQAAAAASUVORK5CYII=';

  static Future<void> init() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = packageInfo.version;
    } catch (_) {}
  }

  // Helper Standardisasi & Format Rupiah Terpusat
  static String formatCurrency(String? value) {
    if (value == null || value.trim().isEmpty || value == '-') return '-';
    final cleaned = value.trim();

    // Jika sudah mengandung simbol Rp secara manual dari database, langsung kembalikan
    if (cleaned.toLowerCase().contains('rp')) return cleaned;

    final numOnly = cleaned.replaceAll(RegExp(r'\D'), '');
    final parsed = int.tryParse(numOnly);
    if (parsed != null && parsed > 0) {
      final buffer = StringBuffer();
      final str = parsed.toString();
      int count = 0;
      for (int i = str.length - 1; i >= 0; i--) {
        buffer.write(str[i]);
        count++;
        if (count % 3 == 0 && i != 0) {
          buffer.write('.');
        }
      }
      return 'Rp ${buffer.toString().split('').reversed.join('')}';
    }
    return cleaned; // Fallback untuk teks non-numerik seperti "NEGO" atau "GRATIS"
  }

  // Helper Menghitung Sisa Hari Masa Aktif
  static ({int sisa, bool isExpired, bool isWarning, bool isValid}) getSisaHari(
    String? tanggalStr,
  ) {
    if (tanggalStr == null || tanggalStr.trim().isEmpty) {
      return (sisa: 999, isExpired: false, isWarning: false, isValid: false);
    }
    try {
      String sanitizedStr = tanggalStr.trim();

      // Map nama bulan lokal/singkat ke format angka ISO
      final bulanMap = {
        'jan': '01',
        'feb': '02',
        'mar': '03',
        'apr': '04',
        'mei': '05',
        'jun': '06',
        'jul': '07',
        'agu': '08',
        'sep': '09',
        'okt': '10',
        'nov': '11',
        'des': '12',
      };

      final parts = sanitizedStr.split(' ');
      if (parts.length == 3) {
        final day = parts[0].padLeft(2, '0');
        final bulanLower = parts[1].toLowerCase();
        final month = bulanMap[bulanLower] ??
            bulanMap[bulanLower.substring(0, 3)] ??
            '01';
        final year = parts[2];
        sanitizedStr = '$year-$month-$day';
      }

      final targetDate = DateTime.parse(sanitizedStr);
      final now = DateTime.now();
      final currentDate = DateTime(now.year, now.month, now.day);
      final sisa = targetDate.difference(currentDate).inDays;
      return (
        sisa: sisa,
        isExpired: sisa <= 0,
        isWarning: sisa > 0 && sisa <= 30,
        isValid: true,
      );
    } catch (_) {
      return (sisa: 999, isExpired: false, isWarning: false, isValid: false);
    }
  }
}
