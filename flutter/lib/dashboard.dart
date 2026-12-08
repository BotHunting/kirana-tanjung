import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart'
    show
        appValue,
        appNormalisePhone,
        appOpenWhatsApp,
        appOpenUrl,
        appFormatDate,
        EmptyState,
        IconBadge,
        CatalogIcon,
        StatusChip,
        InfoLine,
        appSearches;
import 'config.dart';
import 'analytics.dart';
import 'wa_broadcast.dart';
import 'csv_export.dart';
import 'csv_import.dart';
import 'package:intl/intl.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({
    super.key,
    required this.name,
    required this.role,
    required this.username,
    required this.desain,
    required this.percetakan,
    required this.boutique,
    required this.fashion,
    required this.surat,
    required this.biroJasa,
    required this.orders,
    required this.currentVersion,
    required this.latestVersion,
    required this.changelog,
    required this.updateUrl,
    required this.onEdit,
    required this.onAdd,
    required this.onDelete,
    required this.onPrintKuasa,
    required this.onUpdateOrder,
    required this.onAddOrder,
    required this.onDeleteOrder,
    required this.onPrintKwitansi,
    this.onRefresh,
  });

  final String name;
  final String role;
  final String username;
  final List<dynamic> desain;
  final List<dynamic> percetakan;
  final List<dynamic> boutique;
  final List<dynamic> fashion;
  final List<dynamic> surat;
  final List<dynamic> biroJasa;
  final List<dynamic> orders;
  final String currentVersion;
  final String? latestVersion;
  final String? changelog;
  final String? updateUrl;
  final void Function(String sheetName, dynamic item) onEdit;
  final void Function(String sheetName) onAdd;
  final void Function(String sheetName, dynamic item) onDelete;
  final void Function(dynamic item) onPrintKuasa;
  final Future<bool> Function(String sheetName, int rowIndex, Map<String, String> values) onUpdateOrder;
  final Future<bool> Function(String sheetName, Map<String, String> values) onAddOrder;
  final Future<bool> Function(String sheetName, int rowIndex) onDeleteOrder;
  final void Function(dynamic item) onPrintKwitansi;
  final VoidCallback? onRefresh;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  String query = '';
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _showChangelogDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Pembaruan v${widget.latestVersion}',
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catatan Perubahan:',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 6),
            Text(widget.changelog ?? 'Sistem optimalisasi performa.',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, color: const Color(0xFF64748B), height: 1.5)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              final uri = Uri.parse(widget.updateUrl!);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: const Text('Update Sekarang'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String role) {
    Color bgColor;
    Color textColor;
    String label = role.toUpperCase();

    switch (role.toLowerCase()) {
      case 'admin':
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFDC2626);
        break;
      case 'staff':
        bgColor = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF2563EB);
        break;
      default:
        bgColor = const Color(0xFFF1F5F9);
        textColor = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  /// Bottom sheet pemilih divisi untuk tombol "+ Tambah".
  void _showAddSheetPicker() {
    const options = <(String label, String sheet, IconData icon)>[
      ('IT & Web', 'Desain', Icons.language),
      ('Percetakan', 'Percetakan', Icons.print),
      ('Konveksi', 'Boutique', Icons.factory_outlined),
      ('Fashion', 'Fashion', Icons.checkroom_outlined),
      ('Surat', 'Surat', Icons.description_outlined),
      ('Biro Jasa', 'Biro Jasa', Icons.directions_car_outlined),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Tambah Data ke Divisi',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF172033))),
            const SizedBox(height: 10),
            for (final (label, sheet, icon) in options)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: const Color(0xFF1769FF), size: 20),
                title: Text(label,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFF94A3B8)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onAdd(sheet);
                },
              ),
          ],
        ),
      ),
    );
  }

  // ===== KPI strip helpers =====
  double get _omzet => widget.orders.fold<double>(
      0,
      (sum, o) =>
          sum + AppConfig.parseHarga(appValue(o, 'total_estimasi')));

  int get _selesaiCount => widget.orders
      .where((o) =>
          appValue(o, 'status_order', fallback: 'BARU')
              .toString()
              .toUpperCase() ==
          'SELESAI')
      .length;

  int get _katalogCount =>
      widget.desain.length +
      widget.percetakan.length +
      widget.boutique.length +
      widget.fashion.length +
      widget.surat.length +
      widget.biroJasa.length;

  String _compactRp(double v) {
    if (v >= 1000000) {
      final jt = v / 1000000;
      return 'Rp ${jt == jt.roundToDouble() ? jt.toStringAsFixed(0) : jt.toStringAsFixed(1)}jt';
    }
    if (v >= 1000) return 'Rp ${(v / 1000).floor()}rb';
    return AppConfig.formatCurrency('${v.round()}');
  }

  Widget _kpiItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF172033))),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ],
      ),
    );
  }

  void _openWABroadcast() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WABroadcastPage(
          biroJasa: widget.biroJasa,
          username: widget.username,
        ),
      ),
    );
  }

  Widget _buildExportButton(
      {required String label, required VoidCallback onTap}) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundColor: const Color(0xFF1769FF),
        side: const BorderSide(color: Color(0xFF1769FF)),
      ),
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.download_rounded, color: Color(0xFF1769FF)),
            const SizedBox(width: 12),
            Text('Export CSV',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pilih kategori untuk export:',
                style: GoogleFonts.plusJakartaSans(fontSize: 12)),
            const SizedBox(height: 16),
            _ExportOption(
              label: 'Desain',
              count: widget.desain.length,
              onTap: () => _exportCSV('Desain'),
            ),
            const SizedBox(height: 8),
            _ExportOption(
              label: 'Percetakan',
              count: widget.percetakan.length,
              onTap: () => _exportCSV('Percetakan'),
            ),
            const SizedBox(height: 8),
            _ExportOption(
              label: 'Boutique',
              count: widget.boutique.length,
              onTap: () => _exportCSV('Boutique'),
            ),
            const SizedBox(height: 8),
            _ExportOption(
              label: 'Fashion',
              count: widget.fashion.length,
              onTap: () => _exportCSV('Fashion'),
            ),
            const SizedBox(height: 8),
            _ExportOption(
              label: 'Surat',
              count: widget.surat.length,
              onTap: () => _exportCSV('Surat'),
            ),
            const SizedBox(height: 8),
            _ExportOption(
              label: 'Biro Jasa',
              count: widget.biroJasa.length,
              onTap: () => _exportCSV('Biro Jasa'),
            ),
            if (widget.role == 'admin') ...[
              const SizedBox(height: 8),
              _ExportOption(
                label: 'Users',
                count: 0, // Users data not fetched yet
                onTap: () => _exportCSV('Users'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal',
                style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.upload_file, color: Color(0xFF1769FF)),
            const SizedBox(width: 12),
            Text('Import CSV',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pilih kategori untuk import:',
                style: GoogleFonts.plusJakartaSans(fontSize: 12)),
            const SizedBox(height: 16),
            _ImportOption(
              label: 'Desain',
              onTap: () => _openImportDialog('Desain'),
            ),
            const SizedBox(height: 8),
            _ImportOption(
              label: 'Percetakan',
              onTap: () => _openImportDialog('Percetakan'),
            ),
            const SizedBox(height: 8),
            _ImportOption(
              label: 'Boutique',
              onTap: () => _openImportDialog('Boutique'),
            ),
            const SizedBox(height: 8),
            _ImportOption(
              label: 'Biro Jasa',
              onTap: () => _openImportDialog('Biro Jasa'),
            ),
            if (widget.role == 'admin') ...[
              const SizedBox(height: 8),
              _ImportOption(
                label: 'Users',
                onTap: () => _openImportDialog('Users'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal',
                style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openImportDialog(String category) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => CSVImportDialog(
        category: category,
        onImport: (category, data) async {
          // For now, return false to indicate not implemented
          await Future.delayed(const Duration(seconds: 1));
          return false;
        },
      ),
    );
  }

  Future<void> _exportCSV(String category) async {
    Navigator.pop(context);

    try {
      String csvContent = '';
      String filename = '';

      switch (category) {
        case 'Desain':
          csvContent = await CSVExportService.exportDesain(widget.desain);
          filename = 'desain_${_getTimestamp()}.csv';
          break;
        case 'Percetakan':
          csvContent =
              await CSVExportService.exportPercetakan(widget.percetakan);
          filename = 'percetakan_${_getTimestamp()}.csv';
          break;
        case 'Boutique':
          csvContent = await CSVExportService.exportBoutique(widget.boutique);
          filename = 'boutique_${_getTimestamp()}.csv';
          break;
        case 'Fashion':
          csvContent = await CSVExportService.exportKatalog(widget.fashion, 'fashion');
          filename = 'fashion_${_getTimestamp()}.csv';
          break;
        case 'Surat':
          csvContent = await CSVExportService.exportKatalog(widget.surat, 'surat');
          filename = 'surat_${_getTimestamp()}.csv';
          break;
        case 'Biro Jasa':
          csvContent = await CSVExportService.exportBiroJasa(widget.biroJasa);
          filename = 'biro_jasa_${_getTimestamp()}.csv';
          break;
        case 'Users':
          csvContent = await CSVExportService.exportUsers([]);
          filename = 'users_${_getTimestamp()}.csv';
          break;
      }

      final file = await CSVExportService.saveCSVToFile(csvContent, filename);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export berhasil: ${file.path}'),
            backgroundColor: const Color(0xFF0C9B77),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export gagal: $e'),
            backgroundColor: const Color(0xFFE5484D),
          ),
        );
      }
    }
  }

  String _getTimestamp() {
    final now = DateTime.now();
    return DateFormat('yyyyMMdd_HHmmss').format(now);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.role == 'admin';
    final isStaff = widget.role == 'staff';
    final canEdit = isAdmin || isStaff;
    final canDelete = isAdmin;
    final canAdd = isAdmin || isStaff;
    final canManageOrders = isAdmin || isStaff;

    // Tab count: Analytics + 6 data tabs + Orders + (Users if admin)
    final tabCount = 1 + 6 + 1 + (isAdmin ? 1 : 0);

    return DefaultTabController(
      length: tabCount,
      child: ListView(
        key: const ValueKey('admin'),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DASHBOARD',
                        style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF1769FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('Halo, ${widget.name}',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('Database Explorer (v${widget.currentVersion})',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11, color: const Color(0xFF64748B))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildRoleBadge(widget.role),
            ],
          ),
          const SizedBox(height: 5),
          if (widget.updateUrl != null)
            Align(
              alignment: Alignment.centerRight,
              child: FadeTransition(
                opacity: _pulseAnimation,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1769FF),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(50, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _showChangelogDialog(context),
                  icon: const Icon(Icons.system_update_rounded, size: 14),
                  label: const Text('Update Tersedia',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          const SizedBox(height: 12),
          // Baris aksi ringkas: + Tambah (pilih divisi), WA Broadcast, Refresh
          if (canAdd || widget.role == 'admin' || widget.role == 'staff')
            Row(
              children: [
                if (canAdd)
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1769FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _showAddSheetPicker,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text('Tambah',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (canAdd && (widget.role == 'admin' || widget.role == 'staff'))
                  const SizedBox(width: 8),
                if (widget.role == 'admin' || widget.role == 'staff') ...[
                  IconButton.filledTonal(
                    tooltip: 'WA Broadcast',
                    onPressed: _openWABroadcast,
                    icon: const Icon(Icons.send_rounded, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF16A34A).withValues(alpha: 0.12),
                      foregroundColor: const Color(0xFF16A34A),
                    ),
                  ),
                  if (widget.onRefresh != null)
                    IconButton.filledTonal(
                      tooltip: 'Refresh data',
                      onPressed: widget.onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF1769FF).withValues(alpha: 0.12),
                        foregroundColor: const Color(0xFF1769FF),
                      ),
                    ),
                ],
              ],
            ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: 'Cari data di tab aktif...',
              prefixIcon: Icon(Icons.search_rounded),
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          // KPI strip ringkas: Orders, Omzet, Selesai, Katalog
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EBF2)),
            ),
            child: Row(
              children: [
                _kpiItem('${widget.orders.length}', 'Orders',
                    const Color(0xFF1769FF)),
                _kpiItem(_compactRp(_omzet), 'Omzet',
                    const Color(0xFF0C9B77)),
                _kpiItem('$_selesaiCount', 'Selesai',
                    const Color(0xFF15803D)),
                _kpiItem('$_katalogCount', 'Katalog',
                    const Color(0xFF6556D9)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE7EBF2))),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerHeight: 0,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                indicatorPadding:
                    const EdgeInsets.symmetric(horizontal: 8),
                labelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w600),
                tabs: [
                  const Tab(text: 'Analytics'),
                  const Tab(text: 'Desain'),
                  const Tab(text: 'Cetak'),
                  const Tab(text: 'Konveksi'),
                  const Tab(text: 'Fashion'),
                  const Tab(text: 'Surat'),
                  const Tab(text: 'Jasa'),
                  const Tab(text: 'Order'),
                  if (isAdmin) const Tab(text: 'Users'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildExportButton(
                  label: 'Export CSV',
                  onTap: () => _showExportDialog(context),
                ),
              ),
              const SizedBox(width: 8),
              if (isAdmin)
                Expanded(
                  child: _buildExportButton(
                    label: 'Import CSV',
                    onTap: () => _showImportDialog(context),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 420, // Increased height for Orders tab
            child: TabBarView(children: [
              AnalyticsDashboard(
                desain: widget.desain,
                percetakan: widget.percetakan,
                boutique: widget.boutique,
                biroJasa: widget.biroJasa,
              ),
              AdminDataList(
                  items: widget.desain,
                  titleKey: 'nama',
                  statusKey: 'status',
                  sheetName: 'Desain',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              AdminDataList(
                  items: widget.percetakan,
                  titleKey: 'deskripsi',
                  statusKey: 'status',
                  sheetName: 'Percetakan',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              AdminDataList(
                  items: widget.boutique,
                  titleKey: 'judul',
                  statusKey: 'status',
                  sheetName: 'Boutique',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              AdminDataList(
                  items: widget.fashion,
                  titleKey: 'judul',
                  statusKey: 'status',
                  sheetName: 'Fashion',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              AdminDataList(
                  items: widget.surat,
                  titleKey: 'judul',
                  statusKey: 'status',
                  sheetName: 'Surat',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              AdminDataList(
                  items: widget.biroJasa,
                  titleKey: 'nomor_kendaraan',
                  statusKey: 'durasi',
                  sheetName: 'Biro Jasa',
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  onPrintKuasa: widget.onPrintKuasa,
                  query: query),
              OrdersManagement(
                orders: widget.orders,
                username: widget.username,
                role: widget.role,
                canManageOrders: canManageOrders,
                onUpdateOrder: widget.onUpdateOrder,
                onAddOrder: widget.onAddOrder,
                onDeleteOrder: widget.onDeleteOrder,
                onPrintKwitansi: widget.onPrintKwitansi,
              ),
              if (isAdmin)
                UsersList(
                  username: widget.username,
                  onEdit: widget.onEdit,
                  query: query,
                ),
            ]),
          ),
        ],
      ),
    );
  }
}

class AdminDataList extends StatelessWidget {
  const AdminDataList(
      {super.key,
      required this.items,
      required this.titleKey,
      required this.statusKey,
      required this.sheetName,
      required this.canEdit,
      required this.canDelete,
      required this.onEdit,
      required this.onDelete,
      required this.query,
      required this.onPrintKuasa});
  final List<dynamic> items;
  final String titleKey;
  final String statusKey;
  final String sheetName;
  final bool canEdit;
  final bool canDelete;
  final void Function(String sheetName, dynamic item) onEdit;
  final void Function(String sheetName, dynamic item) onDelete;
  final String query;
  final void Function(dynamic item) onPrintKuasa;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState(message: 'Belum ada data.');
    final filteredItems = items.where((item) {
      final fields = sheetName == 'Desain'
          ? ['nama', 'deskripsi', 'tag', 'status']
          : sheetName == 'Percetakan'
              ? ['deskripsi', 'harga', 'status']
              : sheetName == 'Boutique' ||
                      sheetName == 'Fashion' ||
                      sheetName == 'Surat'
                  ? [
                      'judul',
                      'kategori',
                      'deskripsi',
                      'harga',
                      'min_order',
                      'status'
                    ]
                  : [
                      'layanan',
                      'nama',
                      'merek',
                      'type',
                      'nomor_kendaraan',
                      'deskripsi',
                      'durasi'
                    ];
      return appSearches(item, query, fields);
    }).toList();

    if (sheetName == 'Biro Jasa') {
      filteredItems.sort((a, b) {
        final dateA = DateTime.tryParse(appValue(a, 'aktif'));
        final dateB = DateTime.tryParse(appValue(b, 'aktif'));
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateA.compareTo(dateB);
      });
    }

    if (filteredItems.isEmpty) {
      return const EmptyState(message: 'Data tidak ditemukan.');
    }
    return ListView.separated(
      padding: const EdgeInsets.only(top: 14),
      itemCount: filteredItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = filteredItems[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EBF2))),
          child: sheetName == 'Biro Jasa'
              ? AdminJasaRow(
                  item: item,
                  canEdit: canEdit,
                  canDelete: canDelete,
                  onEdit: () => onEdit(sheetName, item),
                  onDelete: () => onDelete(sheetName, item),
                  onPrintKuasa: () => onPrintKuasa(item),
                )
              : Row(children: [
                  if (sheetName == 'Percetakan') ...[
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CatalogIcon(
                        value: appValue(item, 'ikon'),
                        status: appValue(item, statusKey),
                        size: 42,
                        enableZoom: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ] else if (sheetName == 'Desain') ...[
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CatalogIcon(
                        value: appValue(item, 'linkgambar'),
                        status: appValue(item, statusKey),
                        size: 42,
                        enableZoom: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ] else if (sheetName == 'Boutique' ||
                      sheetName == 'Fashion' ||
                      sheetName == 'Surat') ...[
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CatalogIcon(
                        value: appValue(item, 'gambar_url'),
                        status: appValue(item, statusKey),
                        size: 42,
                        enableZoom: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                      child: Text(
                          appValue(item, titleKey, fallback: 'Tanpa nama'),
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12, fontWeight: FontWeight.w800))),
                  Builder(builder: (context) {
                    final s = appValue(item, statusKey, fallback: 'ON PROCESS')
                        .toUpperCase();
                    Color c = const Color(0xFF1769FF);
                    if (s == 'SELESAI' || s == 'AKTIF') {
                      c = const Color(0xFF0C9B77);
                    } else if (s == 'DITOLAK' || s == 'DIARSIPKAN') {
                      c = const Color(0xFFE5484D);
                    }
                    return StatusChip(label: s, color: c);
                  }),
                  if (canEdit)
                    IconButton(
                        tooltip: 'Edit data',
                        onPressed: () => onEdit(sheetName, item),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        color: const Color(0xFF1769FF)),
                  if (canDelete)
                    IconButton(
                        tooltip: 'Hapus data',
                        onPressed: () => onDelete(sheetName, item),
                        icon: const Icon(Icons.delete_outline, size: 19),
                        color: const Color(0xFFE5484D)),
                ]),
        );
      },
    );
  }
}

class AdminJasaRow extends StatelessWidget {
  const AdminJasaRow(
      {super.key,
      required this.item,
      required this.canEdit,
      required this.canDelete,
      required this.onEdit,
      required this.onDelete,
      required this.onPrintKuasa});
  final dynamic item;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPrintKuasa;

  @override
  Widget build(BuildContext context) {
    final phone = appNormalisePhone(appValue(item, 'whatsapp'));
    final message =
        'Halo ${appValue(item, 'nama')}, status layanan ${appValue(item, 'layanan')} untuk kendaraan ${appValue(item, 'nomor_kendaraan')}.';
    final layanan = appValue(item, 'layanan').toUpperCase();

    // Kalkulasi sisa hari dan status kedaluwarsa
    final expiry = AppConfig.getSisaHari(appValue(item, 'aktif'));
    final hIndicator = expiry.isValid
        ? (expiry.isExpired
            ? ' (H+${expiry.sisa.abs()})'
            : ' (H-${expiry.sisa})')
        : '';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const IconBadge(icon: Icons.directions_car, color: Color(0xFF0C9B77)),
        const SizedBox(width: 12),
        Expanded(
            child: Text(
                '$layanan • ${appValue(item, 'nomor_kendaraan', fallback: '-')}',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800))),
        StatusChip(
            label:
                '${appValue(item, 'durasi', fallback: 'ON PROCESS')}$hIndicator',
            color: expiry.isExpired
                ? const Color(0xFFE5484D)
                : const Color(0xFF1769FF)),
      ]),
      if (expiry.isExpired || expiry.isWarning) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: expiry.isExpired
                ? const Color(0xFFFEE2E2)
                : const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: expiry.isExpired
                  ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                  : const Color(0xFFF59E0B).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Icon(
                expiry.isExpired
                    ? Icons.warning_rounded
                    : Icons.access_time_rounded,
                size: 14,
                color: expiry.isExpired
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFD97706),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  expiry.isExpired
                      ? 'KEDALUWARSA (${expiry.sisa.abs()} hari)'
                      : 'Mendekati Jatuh Tempo (${expiry.sisa} hari lagi)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: expiry.isExpired
                        ? const Color(0xFF991B1B)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
              if (phone.isNotEmpty)
                GestureDetector(
                  onTap: () async {
                    final text = 'Halo Bapak/Ibu ${appValue(item, 'nama')},\n\n'
                        'Menginfokan bahwa masa berlaku $layanan untuk kendaraan *${appValue(item, 'nomor_kendaraan')}* akan jatuh tempo pada *${appValue(item, 'aktif')}* (${expiry.sisa} hari lagi).\n\n'
                        'Segera perpanjang di Natala Studio (by Kirana Tanjung) agar tetap aman. Terima kasih!';
                    appOpenWhatsApp(phone, text);
                  },
                  child: const Icon(Icons.send_rounded,
                      size: 16, color: Color(0xFF16A34A)),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      InfoLine(label: 'Nama', value: appValue(item, 'nama')),
      if (appValue(item, 'merek').isNotEmpty)
        InfoLine(
            label: 'Merk/Type',
            value: '${appValue(item, 'merek')} / ${appValue(item, 'type')}'),
      if (appValue(item, 'aktif').isNotEmpty)
        InfoLine(
            label: 'Masa Aktif', value: appFormatDate(appValue(item, 'aktif'))),
      Wrap(spacing: 4, children: [
        if (canEdit)
          IconButton(
              tooltip: 'Edit data',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              color: const Color(0xFF1769FF)),
        if (canDelete)
          IconButton(
              tooltip: 'Hapus data',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              color: const Color(0xFFF43F5E)),
        IconButton(
            tooltip: 'Cetak surat kuasa',
            onPressed: onPrintKuasa,
            icon: const Icon(Icons.description_outlined),
            color: const Color(0xFF6556D9)),
        if (appValue(item, 'foto_stnk').isNotEmpty)
          IconButton(
              tooltip: 'Lihat STNK',
              onPressed: () => appOpenUrl(appValue(item, 'foto_stnk')),
              icon: const Icon(Icons.image_outlined),
              color: const Color(0xFF0C9B77)),
        if (phone.isNotEmpty)
          IconButton(
              tooltip: 'WhatsApp',
              onPressed: () => appOpenWhatsApp(phone, message),
              icon: const Icon(Icons.chat_outlined),
              color: const Color(0xFF16A34A)),
      ]),
    ]);
  }
}

class UsersList extends StatelessWidget {
  const UsersList({
    super.key,
    required this.username,
    required this.onEdit,
    required this.query,
  });

  final String username;
  final void Function(String sheetName, dynamic item) onEdit;
  final String query;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F9FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBAE6FD)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF0284C7)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Manage user roles. Admin tidak bisa mengubah role sendiri.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: const Color(0xFF0369A1),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EBF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fitur Users Tab',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF172033),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Memerlukan integrasi backend untuk fetch data users dari sheet Users.\n\n'
                  'Fitur yang akan diimplementasikan:\n'
                  '• List semua user dengan role badge\n'
                  '• Dropdown untuk mengubah role (admin/staff/user)\n'
                  '• Konfirmasi sebelum mengubah role\n'
                  '• Admin tidak bisa mengubah role sendiri',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

IconData _getIconForCategory(String category) {
  switch (category) {
    case 'Desain':
      return Icons.language;
    case 'Percetakan':
      return Icons.print;
    case 'Boutique':
      return Icons.shopping_bag_outlined;
    case 'Biro Jasa':
      return Icons.directions_car;
    case 'Users':
      return Icons.people_outline;
    default:
      return Icons.description;
  }
}

class _ExportOption extends StatelessWidget {
  const _ExportOption({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(
              _getIconForCategory(label),
              color: const Color(0xFF1769FF),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1769FF).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1769FF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(
              _getIconForCategory(label),
              color: const Color(0xFF1769FF),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 16, color: Color(0xFF64748B)),
          ],
        ),
      ),
    );
  }
}

class EditDataSheet extends StatefulWidget {
  const EditDataSheet(
      {super.key,
      required this.sheetName,
      required this.item,
      required this.isNew,
      required this.onSave});

  final String sheetName;
  final dynamic item;
  final bool isNew;
  final Future<bool> Function(Map<String, String> values) onSave;

  @override
  State<EditDataSheet> createState() => _EditDataSheetState();
}

class _EditDataSheetState extends State<EditDataSheet> {
  late final Map<String, TextEditingController> controllers;
  late final Map<String, String> selections;
  final Set<String> varianSelected = {};
  bool saving = false;

  static const List<String> _katalogEkstra = [
    'pic_id',
    'tipe_order',
    'shopee_url',
    'wa_url',
    'diskon',
  ];

  List<String> get fields {
    if (widget.sheetName == 'Desain') {
      return [
        'nama',
        'deskripsi',
        'linkgambar',
        'tag',
        'whatsapp',
        'status',
        'harga',
        'varian',
        ..._katalogEkstra,
      ];
    }
    if (widget.sheetName == 'Percetakan') {
      return [
        'deskripsi',
        'harga',
        'ikon',
        'whatsapp',
        'status',
        'keterangan',
        'min_order',
        ..._katalogEkstra,
      ];
    }
    if (widget.sheetName == 'Boutique' || widget.sheetName == 'Fashion') {
      final isFashion = widget.sheetName == 'Fashion';
      return [
        'judul',
        'kategori',
        'deskripsi',
        'harga',
        if (isFashion) 'stok' else 'min_order',
        'gambar_url',
        'status',
        'varian',
        ..._katalogEkstra,
      ];
    }
    if (widget.sheetName == 'Surat') {
      return [
        'judul',
        'kategori',
        'deskripsi',
        'harga',
        'estimasi',
        'gambar_url',
        'status',
        ..._katalogEkstra,
      ];
    }
    return [
      'layanan',
      'nama',
      'merek',
      'type',
      'nomor_kendaraan',
      'deskripsi',
      'durasi',
      'whatsapp',
      'aktif',
      'foto_stnk',
    ];
  }

  @override
  void initState() {
    super.initState();
    controllers = {
      for (final field in fields)
        field: TextEditingController(text: appValue(widget.item, field)),
    };
    selections = {
      if (widget.sheetName == 'Desain')
        'status': _choiceValue(appValue(widget.item, 'status'),
            ['ON PROCESS', 'SELESAI', 'DITOLAK'], 'ON PROCESS'),
      if (widget.sheetName == 'Percetakan')
        'status': _choiceValue(
            appValue(widget.item, 'status'), ['AKTIF', 'DIARSIPKAN'], 'AKTIF'),
      if (widget.sheetName == 'Boutique')
        'kategori': _choiceValue(appValue(widget.item, 'kategori'),
            ['BOUTIQUE', 'KONVEKSI'], 'BOUTIQUE'),
      if (widget.sheetName == 'Boutique')
        'status': _choiceValue(
            appValue(widget.item, 'status'), ['AKTIF', 'DITOLAK'], 'AKTIF'),
      if (widget.sheetName == 'Fashion')
        'status': _choiceValue(appValue(widget.item, 'status'),
            ['READY', 'HABIS', 'PRE-ORDER', 'AKTIF', 'DITOLAK'], 'READY'),
      if (widget.sheetName == 'Surat')
        'status': _choiceValue(appValue(widget.item, 'status'),
            ['LAYANAN', 'SELESAI', 'DITOLAK'], 'LAYANAN'),
      if (['Desain', 'Percetakan', 'Boutique', 'Fashion', 'Surat']
          .contains(widget.sheetName))
        'pic_id': _choiceValue(
            appValue(widget.item, 'pic_id'),
            ['zain', 'nia', 'faris', 'adi', 'sahri'],
            widget.sheetName == 'Surat'
                ? 'sahri'
                : widget.sheetName == 'Fashion'
                    ? 'nia'
                    : 'zain'),
      if (['Desain', 'Percetakan', 'Boutique', 'Fashion']
          .contains(widget.sheetName))
        'tipe_order': _choiceValue(appValue(widget.item, 'tipe_order'),
            ['direct', 'preorder'], 'direct'),
      if (widget.sheetName == 'Surat')
        'tipe_order': _choiceValue(appValue(widget.item, 'tipe_order'),
            ['quote', 'direct', 'preorder'], 'quote'),
      if (widget.sheetName == 'Biro Jasa')
        'layanan': _choiceValue(appValue(widget.item, 'layanan'),
            ['KIR', 'SAMSAT', 'REKOM'], 'KIR'),
      if (widget.sheetName == 'Biro Jasa')
        'durasi': _choiceValue(appValue(widget.item, 'durasi'),
            ['ON PROCESS', 'SELESAI', 'DITOLAK'], 'ON PROCESS'),
    };
    _initVarian();
  }

  void _initVarian() {
    if (!fields.contains('varian')) return;
    final raw = appValue(widget.item, 'varian');
    if (raw.trim().isEmpty) return;
    final presets = <String>[];
    final custom = <String>[];
    for (final token in raw.split(RegExp(r'[,;/|]+'))) {
      final t = token.trim();
      if (t.isEmpty) continue;
      if (AppConfig.varianOptions.any((o) => o.toUpperCase() == t.toUpperCase())) {
        presets.add(AppConfig.varianOptions
            .firstWhere((o) => o.toUpperCase() == t.toUpperCase()));
      } else {
        custom.add(t);
      }
    }
    varianSelected.addAll(presets);
    if (custom.isNotEmpty) {
      controllers['varian']!.text = custom.join(', ');
    }
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);
    final values = <String, String>{
      for (final field in fields) field: controllers[field]!.text.trim(),
    };
    values.addAll(selections);
    if (fields.contains('varian')) {
      final merged = <String>[
        for (final o in AppConfig.varianOptions)
          if (varianSelected.contains(o)) o,
        if (controllers['varian']!.text.trim().isNotEmpty)
          controllers['varian']!.text.trim(),
      ];
      values['varian'] = merged.join(', ');
    }
    if (widget.sheetName == 'Percetakan' && values['status'] == 'AKTIF') {
      values['status'] = 'SELESAI';
    } else if (widget.sheetName == 'Percetakan' &&
        values['status'] == 'DIARSIPKAN') {
      values['status'] = 'DITOLAK';
    }
    final success = await widget.onSave(values);
    if (!mounted) return;
    if (success) Navigator.pop(context);
    setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(top: 70, bottom: bottomInset),
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                        color: const Color(0xFFD8DEE8),
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 18),
                Text('${widget.isNew ? 'Tambah' : 'Edit'} ${widget.sheetName}',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                ...fields.map((field) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildField(field),
                    )),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: saving ? null : save,
                    icon: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_outlined),
                    label: Text(saving
                        ? 'Menyimpan...'
                        : widget.isNew
                            ? 'Simpan Data'
                            : 'Simpan Perubahan'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String field) {
    if (field == 'varian') return _buildVarianField();
    final choices = _choicesFor(field);
    if (choices != null) {
      return DropdownButtonFormField<String>(
        initialValue: selections[field],
        decoration: InputDecoration(labelText: _labelFor(field)),
        items: choices
            .map((choice) =>
                DropdownMenuItem<String>(value: choice, child: Text(choice)))
            .toList(),
        onChanged: (value) {
          if (value != null) setState(() => selections[field] = value);
        },
      );
    }
    if (field == 'aktif') {
      return TextField(
        controller: controllers[field],
        readOnly: true,
        onTap: _pickActiveDate,
        decoration: InputDecoration(
          labelText: 'Masa Aktif',
          hintText: 'Pilih tanggal',
          prefixIcon: const Icon(Icons.calendar_month_outlined),
          suffixIcon: IconButton(
              onPressed: _pickActiveDate,
              icon: const Icon(Icons.edit_calendar_outlined)),
        ),
      );
    }
    return TextField(
      controller: controllers[field],
      maxLines: field == 'deskripsi' ? 3 : 1,
      keyboardType: TextInputType.text,
      decoration: InputDecoration(labelText: _labelFor(field)),
    );
  }

  Widget _buildVarianField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Varian',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final option in AppConfig.varianOptions)
              FilterChip(
                label: Text(option,
                    style: GoogleFonts.plusJakartaSans(fontSize: 11)),
                selected: varianSelected.contains(option),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    varianSelected.add(option);
                  } else {
                    varianSelected.remove(option);
                  }
                }),
                selectedColor: const Color(0xFFEFF6FF),
                checkmarkColor: const Color(0xFF1769FF),
                labelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: varianSelected.contains(option)
                        ? const Color(0xFF1769FF)
                        : const Color(0xFF64748B)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controllers['varian'],
          decoration: const InputDecoration(
            labelText: 'Varian Kustom (opsional)',
            hintText: 'mis. 38-39, Pink, Polos',
            isDense: true,
          ),
        ),
      ],
    );
  }

  List<String>? _choicesFor(String field) {
    if (widget.sheetName == 'Desain' && field == 'status') {
      return ['ON PROCESS', 'SELESAI', 'DITOLAK'];
    }
    if (widget.sheetName == 'Percetakan' && field == 'status') {
      return ['AKTIF', 'DIARSIPKAN'];
    }
    if (widget.sheetName == 'Boutique' && field == 'status') {
      return ['AKTIF', 'DITOLAK'];
    }
    if (widget.sheetName == 'Boutique' && field == 'kategori') {
      return ['BOUTIQUE', 'KONVEKSI'];
    }
    if (widget.sheetName == 'Fashion' && field == 'status') {
      return ['READY', 'HABIS', 'PRE-ORDER', 'AKTIF', 'DITOLAK'];
    }
    if (widget.sheetName == 'Surat' && field == 'status') {
      return ['LAYANAN', 'SELESAI', 'DITOLAK'];
    }
    if (['Desain', 'Percetakan', 'Boutique', 'Fashion', 'Surat']
        .contains(widget.sheetName) &&
        field == 'pic_id') {
      return ['zain', 'nia', 'faris', 'adi', 'sahri'];
    }
    if (['Desain', 'Percetakan', 'Boutique', 'Fashion'].contains(widget.sheetName) &&
        field == 'tipe_order') {
      return ['direct', 'preorder'];
    }
    if (widget.sheetName == 'Surat' && field == 'tipe_order') {
      return ['quote', 'direct', 'preorder'];
    }
    if (widget.sheetName == 'Biro Jasa' && field == 'layanan') {
      return ['KIR', 'SAMSAT', 'REKOM'];
    }
    if (widget.sheetName == 'Biro Jasa' && field == 'durasi') {
      return ['ON PROCESS', 'SELESAI', 'DITOLAK'];
    }
    return null;
  }

  Future<void> _pickActiveDate() async {
    final initial =
        DateTime.tryParse(controllers['aktif']!.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih masa aktif',
    );
    if (picked != null) {
      controllers['aktif']!.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  String _labelFor(String field) {
    const labels = {
      'pic_id': 'PIC',
      'tipe_order': 'Tipe Order',
      'shopee_url': 'Shopee URL',
      'wa_url': 'WhatsApp URL',
      'diskon': 'Diskon (%)',
      'estimasi': 'Estimasi',
      'min_order': 'Min. Order',
      'gambar_url': 'Gambar URL',
      'linkgambar': 'Link Gambar',
      'foto_stnk': 'Foto STNK',
      'nomor_kendaraan': 'No. Kendaraan',
      'stok': 'Stok',
    };
    if (labels.containsKey(field)) return labels[field]!;
    return field
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) =>
            word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  String _choiceValue(String current, List<String> choices, String fallback) {
    final normalized = current.trim().toUpperCase();
    for (final choice in choices) {
      if (choice.toUpperCase() == normalized) return choice;
    }
    return fallback;
  }
}

/// =====================================================================
/// TATA KELOLA ORDER & TRANSAKSI
/// =====================================================================
class OrdersManagement extends StatefulWidget {
  const OrdersManagement({
    super.key,
    required this.orders,
    required this.username,
    required this.role,
    required this.canManageOrders,
    required this.onUpdateOrder,
    required this.onAddOrder,
    required this.onDeleteOrder,
    required this.onPrintKwitansi,
  });

  final List<dynamic> orders;
  final String username;
  final String role;
  final bool canManageOrders;
  final Future<bool> Function(String sheetName, int rowIndex, Map<String, String> values) onUpdateOrder;
  final Future<bool> Function(String sheetName, Map<String, String> values) onAddOrder;
  final Future<bool> Function(String sheetName, int rowIndex) onDeleteOrder;
  final void Function(dynamic item) onPrintKwitansi;

  @override
  State<OrdersManagement> createState() => _OrdersManagementState();
}

class _OrdersManagementState extends State<OrdersManagement> {
  String _searchQuery = '';
  String _statusFilter = 'SEMUA';
  String _divisiFilter = 'SEMUA DIVISI';

  static const _statusOptions = ['SEMUA', 'BARU', 'DIPROSES', 'SELESAI', 'DIBATALKAN'];
  static const _divisiOptions = [
    'SEMUA DIVISI',
    'IT & Web',
    'Percetakan',
    'Konveksi',
    'Fashion Ready',
    'Biro Jasa',
    'Surat',
  ];

  List<dynamic> get _filteredOrders {
    return widget.orders.where((order) {
      // Search filter
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final searchable = [
          appValue(order, 'order_id'),
          appValue(order, 'nama_pemesan'),
          appValue(order, 'produk_jasa'),
          appValue(order, 'detail_item'),
          appValue(order, 'no_wa_pemesan'),
        ].join(' ').toLowerCase();
        if (!searchable.contains(q)) return false;
      }

      // Status filter
      if (_statusFilter != 'SEMUA') {
        final status = appValue(order, 'status_order', fallback: 'BARU').toUpperCase();
        if (status != _statusFilter) return false;
      }

      // Divisi filter
      if (_divisiFilter != 'SEMUA DIVISI') {
        final divisi = appValue(order, 'divisi', fallback: '').toUpperCase();
        final filterUpper = _divisiFilter.toUpperCase();
        // Map display names to sheet values
        final divisiMap = {
          'IT & WEB': 'IT',
          'PERCETAKAN': 'PERCETAKAN',
          'KONVEKSI': 'BOUTIQUE',
          'FASHION READY': 'FASHION',
          'BIRO JASA': 'BIRO JASA',
          'SURAT': 'SURAT',
        };
        final expected = divisiMap[filterUpper] ?? filterUpper;
        if (!divisi.toUpperCase().contains(expected)) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredOrders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Filter Bar
        Card(
          elevation: 0,
          color: const Color(0xFFF8FAFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search field
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Cari Order ID, nama pemesan, detail item...',
                    hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setState(() => _searchQuery = ''),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1769FF), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Filter chips row
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterDropdown(
                        label: 'Status',
                        value: _statusFilter,
                        options: _statusOptions,
                        onChanged: (v) => setState(() => _statusFilter = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildFilterDropdown(
                        label: 'Divisi',
                        value: _divisiFilter,
                        options: _divisiOptions,
                        onChanged: (v) => setState(() => _divisiFilter = v!),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Stats summary (scroll horizontal agar tidak overflow di layar sempit)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildStatChip('Total', filtered.length.toString(), const Color(0xFF1769FF)),
              const SizedBox(width: 8),
              _buildStatChip('Baru', filtered.where((o) => appValue(o, 'status_order', fallback: 'BARU').toUpperCase() == 'BARU').length.toString(), const Color(0xFF1769FF)),
              const SizedBox(width: 8),
              _buildStatChip('Diproses', filtered.where((o) => appValue(o, 'status_order', fallback: 'BARU').toUpperCase() == 'DIPROSES').length.toString(), const Color(0xFFF59E0B)),
              const SizedBox(width: 8),
              _buildStatChip('Selesai', filtered.where((o) => appValue(o, 'status_order', fallback: 'BARU').toUpperCase() == 'SELESAI').length.toString(), const Color(0xFF0C9B77)),
              const SizedBox(width: 8),
              _buildStatChip('Dibatalkan', filtered.where((o) => appValue(o, 'status_order', fallback: 'BARU').toUpperCase() == 'DIBATALKAN').length.toString(), const Color(0xFFE5484D)),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Orders List
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFF94A3B8)),
                      const SizedBox(height: 12),
                      Text(
                        _searchQuery.isEmpty && _statusFilter == 'SEMUA' && _divisiFilter == 'SEMUA DIVISI'
                            ? 'Belum ada data order.'
                            : 'Tidak ada order yang cocok dengan filter.',
                        style: GoogleFonts.plusJakartaSans(fontSize: 13, color: const Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final order = filtered[index];
                    return _OrderCard(
                      order: order,
                      canManageOrders: widget.canManageOrders,
                      onUpdateStatus: (newStatus) => _updateOrderStatus(order, newStatus),
                      onEdit: () => _showEditOrderDialog(order),
                      onDelete: () => _confirmDeleteOrder(order),
                      onWhatsApp: () => _openWhatsApp(order),
                      onPrintKwitansi: () => widget.onPrintKwitansi(order),
                    );
                  },
                ),
        ),

        // Add Order Button (Admin/Staff only)
        if (widget.canManageOrders) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1769FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => _showAddOrderDialog(),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                'Tambah Order Manual',
                style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF64748B)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1769FF), width: 2),
        ),
      ),
      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF172033), fontWeight: FontWeight.w600),
      items: options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }

  Future<void> _updateOrderStatus(dynamic order, String newStatus) async {
    final rowIndex = int.tryParse(appValue(order, 'row_index')) ?? 0;
    if (rowIndex < 2) return;

    final success = await widget.onUpdateOrder('Orders', rowIndex, {'status_order': newStatus});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Status diperbarui ke $newStatus' : 'Gagal memperbarui status'),
          backgroundColor: success ? const Color(0xFF0C9B77) : const Color(0xFFE5484D),
        ),
      );
      if (success) {
        // Trigger refresh by navigating to parent - the parent will refetch
        // For now, just show success message
      }
    }
  }

  Future<void> _showEditOrderDialog(dynamic order) async {
    final rowIndex = int.tryParse(appValue(order, 'row_index')) ?? 0;
    if (rowIndex < 2) return;

    final controllers = <String, TextEditingController>{
      'order_id': TextEditingController(text: appValue(order, 'order_id')),
      'divisi': TextEditingController(text: appValue(order, 'divisi')),
      'pic_id': TextEditingController(text: appValue(order, 'pic_id')),
      'nama_pemesan': TextEditingController(text: appValue(order, 'nama_pemesan')),
      'no_wa_pemesan': TextEditingController(text: appValue(order, 'no_wa_pemesan')),
      'produk_jasa': TextEditingController(text: appValue(order, 'produk_jasa')),
      'varian': TextEditingController(text: appValue(order, 'varian')),
      'qty': TextEditingController(text: appValue(order, 'qty')),
      'total_estimasi': TextEditingController(text: appValue(order, 'total_estimasi')),
      'status_order': TextEditingController(text: appValue(order, 'status_order', fallback: 'BARU')),
      'catatan': TextEditingController(text: appValue(order, 'catatan')),
    };

    String selectedStatus = appValue(order, 'status_order', fallback: 'BARU').toUpperCase();
    String selectedDivisi = appValue(order, 'divisi');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit Order', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField('Order ID', controllers['order_id']!),
                _dialogDropdown('Divisi', const ['IT', 'Percetakan', 'Boutique', 'Fashion', 'Biro Jasa', 'Surat'], selectedDivisi, (v) => setDialogState(() => selectedDivisi = v!)),
                _dialogField('PIC ID', controllers['pic_id']!),
                _dialogField('Nama Pemesan', controllers['nama_pemesan']!),
                _dialogField('No. WhatsApp', controllers['no_wa_pemesan']!, keyboardType: TextInputType.phone),
                _dialogField('Produk/Jasa', controllers['produk_jasa']!),
                _dialogField('Varian', controllers['varian']!),
                _dialogField('Qty', controllers['qty']!, keyboardType: TextInputType.number),
                _dialogField('Total Estimasi (Rp)', controllers['total_estimasi']!, keyboardType: TextInputType.number),
                _dialogDropdown('Status', _statusOptions.where((s) => s != 'SEMUA').toList(), selectedStatus, (v) => setDialogState(() => selectedStatus = v!)),
                _dialogField('Catatan', controllers['catatan']!),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final values = {for (final k in controllers.keys) k: controllers[k]!.text.trim()};
                values['status_order'] = selectedStatus;
                values['divisi'] = selectedDivisi;
                final success = await widget.onUpdateOrder('Orders', rowIndex, values);
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Order berhasil diperbarui' : 'Gagal memperbarui order'),
                      backgroundColor: success ? const Color(0xFF0C9B77) : const Color(0xFFE5484D),
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController controller, {TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF64748B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _dialogDropdown(String label, List<String> options, String value, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF64748B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _confirmDeleteOrder(dynamic order) async {
    final orderId = appValue(order, 'order_id', fallback: 'order ini');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Order?'),
        content: Text('Order "$orderId" akan dihapus permanen dari spreadsheet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE5484D)),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final rowIndex = int.tryParse(appValue(order, 'row_index')) ?? 0;
      if (rowIndex >= 2) {
        final success = await widget.onDeleteOrder('Orders', rowIndex);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success ? 'Order dihapus' : 'Gagal menghapus order'),
              backgroundColor: success ? const Color(0xFF0C9B77) : const Color(0xFFE5484D),
            ),
          );
        }
      }
    }
  }

  Future<void> _openWhatsApp(dynamic order) async {
    final phone = appNormalisePhone(appValue(order, 'no_wa_pemesan'));
    final nama = appValue(order, 'nama_pemesan', fallback: 'Bapak/Ibu');
    final orderId = appValue(order, 'order_id', fallback: '-');
    final produk = appValue(order, 'produk_jasa', fallback: 'produk/jasa');
    final total = AppConfig.formatCurrency(appValue(order, 'total_estimasi', fallback: '0'));

    if (phone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nomor WhatsApp tidak tersedia'), backgroundColor: Color(0xFFE5484D)),
        );
      }
      return;
    }

    final message =
        'Halo $nama,\n\n'
        'Terima kasih telah memesan di Natala Studio (by Kirana Tanjung).\n\n'
        '📋 *Detail Order:*\n'
        '• Order ID: $orderId\n'
        '• Produk/Jasa: $produk\n'
        '• Total: $total\n\n'
        'Mohon info selengkapnya atau konfirmasi pembayaran.\n\n'
        'Salam,\nTim Natala Studio';

    final uri = AppConfig.getWaUrl(phone, message);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _showAddOrderDialog() async {
    final controllers = <String, TextEditingController>{
      'order_id': TextEditingController(text: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}'),
      'divisi': TextEditingController(text: 'IT'),
      'pic_id': TextEditingController(text: widget.username),
      'nama_pemesan': TextEditingController(),
      'no_wa_pemesan': TextEditingController(),
      'produk_jasa': TextEditingController(),
      'varian': TextEditingController(),
      'qty': TextEditingController(text: '1'),
      'total_estimasi': TextEditingController(text: '0'),
      'status_order': TextEditingController(text: 'BARU'),
      'catatan': TextEditingController(),
    };

    String selectedDivisi = 'IT';
    String selectedStatus = 'BARU';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Tambah Order Baru', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField('Order ID', controllers['order_id']!),
                _dialogDropdown('Divisi', const ['IT', 'Percetakan', 'Boutique', 'Fashion', 'Biro Jasa', 'Surat'], selectedDivisi, (v) => setDialogState(() => selectedDivisi = v!)),
                _dialogField('PIC ID', controllers['pic_id']!),
                _dialogField('Nama Pemesan', controllers['nama_pemesan']!),
                _dialogField('No. WhatsApp', controllers['no_wa_pemesan']!, keyboardType: TextInputType.phone),
                _dialogField('Produk/Jasa', controllers['produk_jasa']!),
                _dialogField('Varian', controllers['varian']!),
                _dialogField('Qty', controllers['qty']!, keyboardType: TextInputType.number),
                _dialogField('Total Estimasi (Rp)', controllers['total_estimasi']!, keyboardType: TextInputType.number),
                _dialogDropdown('Status', _statusOptions.where((s) => s != 'SEMUA').toList(), selectedStatus, (v) => setDialogState(() => selectedStatus = v!)),
                _dialogField('Catatan', controllers['catatan']!),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final values = {for (final k in controllers.keys) k: controllers[k]!.text.trim()};
                values['status_order'] = selectedStatus;
                values['divisi'] = selectedDivisi;
                final success = await widget.onAddOrder('Orders', values);
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Order berhasil ditambahkan' : 'Gagal menambah order'),
                      backgroundColor: success ? const Color(0xFF0C9B77) : const Color(0xFFE5484D),
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

/// =====================================================================
/// ORDER CARD WIDGET
/// =====================================================================
class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.canManageOrders,
    required this.onUpdateStatus,
    required this.onEdit,
    required this.onDelete,
    required this.onWhatsApp,
    required this.onPrintKwitansi,
  });

  final dynamic order;
  final bool canManageOrders;
  final void Function(String) onUpdateStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onWhatsApp;
  final VoidCallback onPrintKwitansi;

  @override
  Widget build(BuildContext context) {
    final status = appValue(order, 'status_order', fallback: 'BARU').toUpperCase();
    final statusColor = _getStatusColor(status);
    final divisiRaw = appValue(order, 'divisi', fallback: '').toUpperCase();
    const divisiLabels = {
      'IT': 'IT & Web',
      'PERCETAKAN': 'Percetakan',
      'BOUTIQUE': 'Konveksi',
      'FASHION': 'Fashion Ready',
      'BIRO JASA': 'Biro Jasa',
      'BIRO_JASA': 'Biro Jasa',
      'SURAT': 'Surat',
    };
    final divisi = divisiLabels[divisiRaw] ?? appValue(order, 'divisi', fallback: '-');
    final total = AppConfig.formatCurrency(appValue(order, 'total_estimasi', fallback: '0'));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EBF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Order ID, Divisi, Status
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appValue(order, 'order_id', fallback: '-'),
                      style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF172033)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      divisi,
                      style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  status,
                  style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w800, color: statusColor),
                ),
              ),
            ],
          ),

          // Status stepper: BARU → DIPROSES → SELESAI (DIBATALKAN = badge saja)
          if (status != 'DIBATALKAN') ...[
            const SizedBox(height: 10),
            _OrderStatusStepper(status: status),
          ],

          const SizedBox(height: 12),

          // Info rows
          _InfoRow(label: 'Tanggal', value: appFormatDate(appValue(order, 'timestamp', fallback: ''))),
          _InfoRow(label: 'Pemesan', value: appValue(order, 'nama_pemesan', fallback: '-')),
          _InfoRow(label: 'WhatsApp', value: appValue(order, 'no_wa_pemesan', fallback: '-')),
          _InfoRow(label: 'PIC', value: appValue(order, 'pic_id', fallback: '-')),
          _InfoRow(label: 'Produk/Jasa', value: appValue(order, 'produk_jasa', fallback: '-')),
          if (appValue(order, 'varian', fallback: '').isNotEmpty)
            _InfoRow(label: 'Varian', value: appValue(order, 'varian')),
          _InfoRow(label: 'Qty', value: appValue(order, 'qty', fallback: '1')),
          _InfoRow(label: 'Total', value: total, valueStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF0C9B77))),
          if (appValue(order, 'catatan', fallback: '').isNotEmpty)
            _InfoRow(label: 'Catatan', value: appValue(order, 'catatan')),

          const SizedBox(height: 12),

          // Action buttons
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Status dropdown for quick update
              if (canManageOrders)
                _buildStatusDropdown(status, onUpdateStatus),
              // WhatsApp
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF16A34A),
                  side: const BorderSide(color: Color(0xFF16A34A)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: onWhatsApp,
                icon: const Icon(Icons.chat_outlined, size: 16),
                label: Text('WA', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              // Kwitansi/PDF
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6556D9),
                  side: const BorderSide(color: Color(0xFF6556D9)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: onPrintKwitansi,
                icon: const Icon(Icons.receipt_outlined, size: 16),
                label: Text('Kwitansi', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              // Edit
              if (canManageOrders)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1769FF),
                    side: const BorderSide(color: Color(0xFF1769FF)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text('Edit', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              // Delete
              if (canManageOrders)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE5484D),
                    side: const BorderSide(color: Color(0xFFE5484D)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: Text('Hapus', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusDropdown(String currentStatus, void Function(String) onUpdate) {
    final options = ['BARU', 'DIPROSES', 'SELESAI', 'DIBATALKAN'];
    return PopupMenuButton<String>(
      initialValue: currentStatus,
      onSelected: onUpdate,
      itemBuilder: (context) => options.map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Status', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_drop_down_rounded, size: 18, color: Color(0xFF64748B)),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'SELESAI':
        return const Color(0xFF0C9B77);
      case 'DIPROSES':
        return const Color(0xFFF59E0B);
      case 'DIBATALKAN':
        return const Color(0xFFE5484D);
      default:
        return const Color(0xFF1769FF);
    }
  }
}

/// Stepper kompak 3 tahap status order: BARU → DIPROSES → SELESAI.
class _OrderStatusStepper extends StatelessWidget {
  const _OrderStatusStepper({required this.status});
  final String status;

  static const _steps = ['BARU', 'DIPROSES', 'SELESAI'];

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(status);
    final activeIndex = current < 0 ? 0 : current;

    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= activeIndex
                    ? const Color(0xFF1769FF)
                    : const Color(0xFFE2E8F0),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= activeIndex
                      ? const Color(0xFF1769FF)
                      : Colors.white,
                  border: Border.all(
                    color: i <= activeIndex
                        ? const Color(0xFF1769FF)
                        : const Color(0xFFCBD5E1),
                    width: 2,
                  ),
                ),
                child: i < activeIndex
                    ? const Icon(Icons.check, size: 11, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 2),
              Text(_steps[i],
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: i <= activeIndex
                          ? const Color(0xFF1769FF)
                          : const Color(0xFF94A3B8))),
            ],
          ),
        ],
      ],
    );
  }
}

/// Simple info row
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueStyle});
  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: const Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: valueStyle ?? GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF172033), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
