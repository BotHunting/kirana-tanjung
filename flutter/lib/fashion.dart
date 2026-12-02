import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'catalog_widgets.dart';
import 'main.dart';

class FashionView extends StatelessWidget {
  const FashionView({
    super.key,
    required this.items,
    required this.onRefresh,
  });

  final List<dynamic> items;
  final Future<void> Function() onRefresh;

  void _kirimPesanWA(Map<String, dynamic> item) async {
    // Prioritaskan wa_url dari sheet; fallback ke wa.me divisi Fashion.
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
    final stok = (item['stok'] ?? '').toString().trim();
    final stokLine = stok.isEmpty ? '' : '\n• *Stok/Kuota*: $stok';
    final message =
        'Halo Kak, saya ingin konsultasi Fashion Ready Stock:\n\n'
        '• *Produk*: ${item['judul']}$stokLine\n'
        '• *Harga*: $hargaTampil\n\n'
        'Bisa info detail ukuran dan ketersediaannya?';
    final waUrl = AppConfig.getWaUrl(AppConfig.waFashion, message);
    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeItems = items.where((item) {
      if (item is! Map) return false;
      final statusVal = (item['status'] ?? '').toString().trim().toUpperCase();
      final status = statusVal.isEmpty ? 'AKTIF' : statusVal;
      return status != 'DITOLAK' && status != 'SEMBUNYIKAN (ARSIPKAN)';
    }).toList();

    if (activeItems.isEmpty) {
      return Center(
        child: Text('Belum ada data produk Fashion',
            style: GoogleFonts.plusJakartaSans()),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: activeItems.length,
        itemBuilder: (context, index) {
          final item = activeItems[index] as Map<String, dynamic>;
          final stok = (item['stok'] ?? '').toString().trim();

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item['gambar_url'] != null &&
                    item['gambar_url'].toString().isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 180,
                      child: CatalogIcon(
                        value: item['gambar_url'].toString(),
                        size: 180,
                        enableZoom: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item['kategori'] ?? 'FASHION',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (stok.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Stok: $stok',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item['judul'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  item['deskripsi'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, color: const Color(0xFF475569)),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PriceTag(item: item),
                          if ((item['varian'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            VarianChip(value: item['varian']),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StockBadge(status: item['status'], item: item),
                        CatalogActionButtons(
                          item: item,
                          onFallbackWa: () => _kirimPesanWA(item),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
