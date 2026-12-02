import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'config.dart';
import 'catalog_widgets.dart';

String _maskData(String value, bool isLoggedIn, {int visiblePrefix = 3, int visibleSuffix = 2}) {
  if (isLoggedIn || value.isEmpty || value == '-') return value;
  if (value.length <= visiblePrefix + visibleSuffix) return 'xxxx';
  final prefix = value.substring(0, visiblePrefix);
  final suffix = value.substring(value.length - visibleSuffix);
  return '$prefix***$suffix';
}

class BiroJasaView extends StatelessWidget {
  const BiroJasaView({
    super.key,
    required this.items,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onShowKuasa,
    required this.isLoggedIn,
    this.layananItems = const [],
  });

  final List<Map<String, dynamic>> items;

  /// Katalog layanan Surat (sheet "Surat") — ditampilkan sebagai section
  /// "Layanan" di atas daftar tracking kendaraan.
  final List<Map<String, dynamic>> layananItems;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final void Function(Map<String, dynamic> item) onShowKuasa;
  final bool isLoggedIn;

  List<Map<String, dynamic>> _filterAndSortItems() {
    final filtered = isLoggedIn
        ? items.where((item) {
            final nama = (item['nama'] ?? '').toString().toLowerCase();
            final nomorUji =
                (item['nomor_kendaraan'] ?? '').toString().toLowerCase();
            final merk =
                (item['merek'] ?? item['type'] ?? '').toString().toLowerCase();
            final q = searchQuery.toLowerCase().trim();
            return nama.contains(q) || nomorUji.contains(q) || merk.contains(q);
          }).toList()
        : List<Map<String, dynamic>>.from(items);

    filtered.sort((a, b) {
      final dateA = DateTime.tryParse(a['aktif']?.toString() ?? '-');
      final dateB = DateTime.tryParse(b['aktif']?.toString() ?? '-');
      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateA.compareTo(dateB);
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _filterAndSortItems();
    final showTracking = AppConfig.siteFlag('show_tracking_section');
    final q = searchQuery.toLowerCase().trim();
    final filteredLayanan = layananItems.where((it) {
      if (q.isEmpty) return true;
      final hay =
          '${it['judul']} ${it['kategori']} ${it['deskripsi']}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();
    final showLayanan = filteredLayanan.isNotEmpty;
    final vehicles = showTracking ? filteredItems : const <Map<String, dynamic>>[];
    final hasHeader = showLayanan && vehicles.isNotEmpty;
    final totalCount = filteredLayanan.length +
        vehicles.length +
        (hasHeader ? 1 : 0) +
        (showLayanan ? 1 : 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STATUS BERKAS & LAYANAN',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1769FF),
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Biro Jasa Transportasi',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pantau progres pengurusan KIR, SAMSAT, dan Rekomendasi.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Cari nama pemilik, no. uji, atau merk...',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: const Color(0xFF94A3B8),
                      ),
                      prefixIcon:
                          const Icon(Icons.search, color: Color(0xFF64748B)),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: totalCount == 0
                  ? Center(
                      child: Text(
                        'Tidak ada data biro jasa ditemukan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    )
                  : RepaintBoundary(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        itemCount: totalCount,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          var offset = 0;
                          if (showLayanan) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'LAYANAN SURAT & ADMINISTRASI',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF94A3B8),
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              );
                            }
                            offset = 1;
                          }
                          final li = index - offset;
                          if (li < filteredLayanan.length) {
                            return _buildLayananCard(
                                context, filteredLayanan[li]);
                          }
                          var vi = li - filteredLayanan.length;
                          if (hasHeader) {
                            if (vi == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'STATUS PENGURUSAN KENDARAAN',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF94A3B8),
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              );
                            }
                            vi -= 1;
                          }
                          return _buildItemCard(context, vehicles[vi]);
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, Map<String, dynamic> item) {
    final nama = _maskData(
        (item['nama'] ?? 'Tanpa Nama').toString(),
        isLoggedIn,
        visiblePrefix: 1,
        visibleSuffix: 1);
    final nomorUji = _maskData(
        (item['nomor_kendaraan'] ?? '-').toString(),
        isLoggedIn,
        visiblePrefix: 1,
        visibleSuffix: 1);
    final merk = isLoggedIn
        ? '${item['merek'] ?? '-'} / ${item['type'] ?? '-'}'
        : '*** / ***';
    final masaAktifStr = _maskData(
        (item['aktif'] ?? item['tanggal'] ?? '').toString(),
        isLoggedIn,
        visiblePrefix: 1,
        visibleSuffix: 1);
    final statusPengurusan = isLoggedIn
        ? (item['durasi'] ?? 'ON PROCESS').toString()
        : '***';
    final isSelesai = statusPengurusan.contains('SELESAI');
    // Tahap stepper: 0=Diterima, 1=Diproses, 2=Selesai; -1=batal/non-aktif
    final statusUpper = statusPengurusan.toUpperCase();
    final trackingStep = !isLoggedIn
        ? -1
        : statusUpper.contains('BATAL') ||
                statusUpper.contains('DITOLAK') ||
                statusUpper.contains('GAGAL')
            ? -1
            : statusUpper.contains('SELESAI') ||
                    statusUpper.contains('LUNAS') ||
                    statusUpper.contains('APPROVED')
                ? 2
                : statusUpper.contains('PROCES') ||
                        statusUpper.contains('DIPROSES') ||
                        statusUpper.contains('VERIFIKASI') ||
                        statusUpper.contains('TINJAU') ||
                        statusUpper.contains('DIANTRI')
                    ? 1
                    : 0;

    final expiry = isLoggedIn
        ? AppConfig.getSisaHari(masaAktifStr)
        : (sisa: 999, isExpired: false, isWarning: false, isValid: false);
    final sisaHari = expiry.sisa;

    String labelH = '';
    if (sisaHari < 0) {
      labelH = 'Lewat ${sisaHari.abs()} hr';
    } else if (sisaHari == 0) {
      labelH = 'Jatuh Tempo Hari Ini';
    } else if (sisaHari <= 30) {
      labelH = 'Sisa $sisaHari hr';
    }

    final bool perluWarning = expiry.isValid && sisaHari <= 30;
    final Color bannerBg = sisaHari <= 0
        ? const Color(0xFFFEE2E2)
        : const Color(0xFFFEF3C7);
    final Color bannerText = sisaHari <= 0
        ? const Color(0xFF991B1B)
        : const Color(0xFF92400E);
    final Color bannerBorder = sisaHari <= 0
        ? const Color(0xFFFCA5A5)
        : const Color(0xFFFCD34D);
    final hpPemilik = isLoggedIn
        ? (item['whatsapp'] ?? '').toString()
        : '';

    final layananRaw = (item['layanan'] ?? '').toString().toUpperCase();
    final IconData jasaIcon = layananRaw == 'KIR'
        ? Icons.local_shipping_outlined
        : layananRaw == 'SAMSAT'
            ? Icons.credit_card_outlined
            : layananRaw == 'REKOM'
                ? Icons.verified_outlined
                : Icons.directions_car_outlined;
    final Color jasaColor = layananRaw == 'KIR'
        ? const Color(0xFF6556D9)
        : layananRaw == 'SAMSAT'
            ? const Color(0xFF1769FF)
            : layananRaw == 'REKOM'
                ? const Color(0xFF0C9B77)
                : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: jasaColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  jasaIcon,
                  color: jasaColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A))),
                    Text('No. Uji: $nomorUji',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1769FF))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelesai
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(statusPengurusan,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isSelesai
                            ? const Color(0xFF15803D)
                            : const Color(0xFF1D4ED8))),
              ),
            ],
          ),
          // Stepper status pengurusan berkas (khusus user login)
          if (trackingStep >= 0) ...[
            const SizedBox(height: 10),
            _TrackingStepper(current: trackingStep),
          ],
          if (perluWarning && isLoggedIn) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: bannerBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bannerBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    sisaHari <= 0
                        ? Icons.error_outline_rounded
                        : Icons.access_time_rounded,
                    size: 15,
                    color: bannerText,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      sisaHari <= 0
                          ? 'KEDALUWARSA ($labelH)'
                          : 'MENDEKATI JATUH TEMPO ($labelH)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: bannerText,
                      ),
                    ),
                  ),
                  if (hpPemilik.isNotEmpty && isLoggedIn)
                    GestureDetector(
                      onTap: () async {
                        final namaRaw = (item['nama'] ?? 'Bapak/Ibu').toString();
                        final masaAktifRaw =
                            (item['aktif'] ?? item['tanggal'] ?? '').toString();
                        final message =
                            'Halo Bapak/Ibu $namaRaw,\n\n'
                            'Menginfokan bahwa masa berlaku $layananRaw untuk kendaraan *${item['nomor_kendaraan']}* akan jatuh tempo pada *$masaAktifRaw* ($sisaHari hari lagi).\n\n'
                            'Segera perpanjang di Natala Studio (by Kirana Tanjung) agar tetap aman. Terima kasih!';
                        final targetPhone = hpPemilik.isNotEmpty
                            ? hpPemilik.replaceAll(RegExp(r'\D'), '')
                            : AppConfig.waBiroJasa;
                        final waUrl = AppConfig.getWaUrl(targetPhone, message);
                        if (await canLaunchUrl(waUrl)) {
                          await launchUrl(waUrl,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                      child: const Icon(Icons.send_rounded,
                          size: 16, color: Color(0xFF16A34A)),
                    ),
                  if (!isLoggedIn)
                    const Icon(Icons.lock_outline_rounded,
                        size: 16, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isLoggedIn) ...[
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Merk / Type: $merk',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: const Color(0xFF64748B))),
                      const SizedBox(height: 2),
                      Text('Masa Aktif: $masaAktifStr',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: const Color(0xFF64748B))),
                    ]),
                IconButton(
                  tooltip: 'Cetak Surat Kuasa',
                  onPressed: () {
                    if (!isLoggedIn) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Silakan login terlebih dahulu untuk melihat/mencetak berkas lengkap.'),
                        ),
                      );
                      return;
                    }
                    onShowKuasa(item);
                  },
                  icon: const Icon(Icons.description_outlined,
                      color: Color(0xFF1769FF)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Kartu katalog layanan Surat (sheet "Surat" / Layanan Biro Jasa).
  Widget _buildLayananCard(BuildContext context, Map<String, dynamic> item) {
    final judul = (item['judul'] ?? item['layanan'] ?? 'Layanan')
        .toString();
    final kategori = (item['kategori'] ?? 'SURAT').toString();
    final deskripsi = (item['deskripsi'] ?? '').toString();
    final estimasi = (item['estimasi'] ?? '').toString();
    final gambar = (item['gambar_url'] ?? '').toString().trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (gambar.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: CachedNetworkImage(
                      imageUrl: gambar,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFFEFF6FF),
                        child: const Icon(Icons.description_outlined,
                            color: Color(0xFF1769FF), size: 26),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.description_outlined,
                      color: Color(0xFF1769FF), size: 26),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A))),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(kategori,
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF047857))),
                        ),
                        StockBadge(status: item['status'], item: item),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (deskripsi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(deskripsi,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 11, color: const Color(0xFF64748B), height: 1.4)),
          ],
          if (estimasi.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.schedule_outlined,
                    size: 13, color: Color(0xFF94A3B8)),
                const SizedBox(width: 4),
                Text('Estimasi: $estimasi',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 10, color: const Color(0xFF94A3B8))),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PriceTag(item: item, fontSize: 13),
                    if ((item['varian'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      VarianChip(value: item['varian']),
                    ],
                  ],
                ),
              ),
              CatalogActionButtons(
                item: item,
                onFallbackWa: () => _kirimPesanLayanan(context, item),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _kirimPesanLayanan(BuildContext context, Map<String, dynamic> item) async {
    final waUrlValue = (item['wa_url'] ?? '').toString().trim();
    if (AppConfig.isHttpUrl(waUrlValue)) {
      final uri = Uri.tryParse(waUrlValue);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    final diskon = AppConfig.diskonPct(item['diskon']);
    final hargaTampil = diskon > 0
        ? '${AppConfig.formatCurrency('${AppConfig.hargaAkhir(item['harga'], item['diskon'])}')} (diskon $diskon%)'
        : AppConfig.formatCurrency('${item['harga']}');
    final message =
        'Halo, saya tertarik dengan layanan:\n\n'
        '• *Layanan*: ${item['judul']}\n'
        '• *Kategori*: ${item['kategori']}\n'
        '• *Harga*: $hargaTampil\n\n'
        'Mohon info selengkapnya. Terima kasih!';
    final waUrl = AppConfig.getWaUrl(AppConfig.waBiroJasa, message);
    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
    }
  }
}

/// Stepper kompak status pengurusan berkas: Diterima ? Diproses ? Selesai.
class _TrackingStepper extends StatelessWidget {
  const _TrackingStepper({required this.current});
  final int current; // 0,1,2

  static const _steps = ['Diterima', 'Diproses', 'Selesai'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= current
                    ? const Color(0xFF0C9B77)
                    : const Color(0xFFE2E8F0),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current
                      ? const Color(0xFF0C9B77)
                      : Colors.white,
                  border: Border.all(
                    color: i <= current
                        ? const Color(0xFF0C9B77)
                        : const Color(0xFFCBD5E1),
                    width: 2,
                  ),
                ),
                child: i < current
                    ? const Icon(Icons.check, size: 10, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 2),
              Text(_steps[i],
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: i <= current
                          ? const Color(0xFF0C9B77)
                          : const Color(0xFF94A3B8))),
            ],
          ),
        ],
      ],
    );
  }
}
