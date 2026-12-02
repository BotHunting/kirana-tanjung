import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';

/// Badge diskon + harga asli tercoret + harga final.
/// Pakai selalu untuk kartu katalog agar konsisten dengan backend.
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.item, this.fontSize = 12});

  final Map<String, dynamic> item;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final harga = AppConfig.parseHarga(item['harga']);
    final diskon = AppConfig.diskonPct(item['diskon']);
    final finalHarga = AppConfig.hargaAkhir(item['harga'], item['diskon']);

    if (harga <= 0) {
      return Text('Harga nego',
          style: GoogleFonts.plusJakartaSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF8993A4)));
    }

    const blue = Color(0xFF1769FF);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (diskon > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFE5484D),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text('-$diskon%',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          const SizedBox(width: 6),
          Text(AppConfig.formatCurrency('$harga'),
              style: GoogleFonts.plusJakartaSans(
                  fontSize: fontSize - 2,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF94A3B8),
                  decoration: TextDecoration.lineThrough)),
          const SizedBox(width: 6),
        ],
        Text(AppConfig.formatCurrency('$finalHarga'),
            style: GoogleFonts.plusJakartaSans(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                color: blue)),
      ],
    );
  }
}

/// Tombol Shopee & WhatsApp standar katalog.
/// - Shopee: hanya tampil bila `shopee_url` valid http(s).
/// - WA: pakai `wa_url` bila valid; fallback ke [onFallbackWa].
class CatalogActionButtons extends StatelessWidget {
  const CatalogActionButtons({
    super.key,
    required this.item,
    this.onFallbackWa,
    this.compact = true,
  });

  final Map<String, dynamic> item;
  final VoidCallback? onFallbackWa;
  final bool compact;

  Future<void> _open(dynamic url) async {
    final uri = Uri.tryParse((url ?? '').toString().trim());
    if (uri == null || !uri.hasScheme) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final shopeeUrl = item['shopee_url']?.toString() ?? '';
    final waUrl = item['wa_url']?.toString() ?? '';
    final hasShopee = AppConfig.isHttpUrl(shopeeUrl);
    final hasWaUrl = AppConfig.isHttpUrl(waUrl);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasShopee)
          IconButton(
            tooltip: 'Buka Shopee',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.shopping_bag_outlined,
                color: Color(0xFFEA580C), size: 20),
            onPressed: () => _open(shopeeUrl),
          ),
        IconButton(
          tooltip: 'Chat WhatsApp',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.chat_bubble_outline_rounded,
              color: Color(0xFF16A34A), size: 20),
          onPressed: hasWaUrl ? () => _open(waUrl) : onFallbackWa,
        ),
      ],
    );
  }
}

/// Chip varian ukuran bila item punya `varian`.
class VarianChip extends StatelessWidget {
  const VarianChip({super.key, required this.value});

  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final v = (value ?? '').toString().trim();
    if (v.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text('Varian: $v',
          style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF475569))),
    );
  }
}

/// Badge status stok ternormalisasi: Tersedia (hijau) / Habis (merah).
class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.status, this.item});

  final dynamic status;

  /// Item katalog opsional — dipakai untuk deteksi Konveksi/pre-order
  /// dan stok <= 0 pada `AppConfig.stockStatus`.
  final Map<String, dynamic>? item;

  @override
  Widget build(BuildContext context) {
    final label = AppConfig.stockStatus(status, item);
    if (label.isEmpty) return const SizedBox.shrink();
    final habis = label == 'Habis';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: habis
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: habis
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF15803D))),
    );
  }
}
