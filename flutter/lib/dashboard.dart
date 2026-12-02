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
        StatTile,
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
    required this.currentVersion,
    required this.latestVersion,
    required this.changelog,
    required this.updateUrl,
    required this.onEdit,
    required this.onAdd,
    required this.onDelete,
    required this.onPrintKuasa,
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
  final String currentVersion;
  final String? latestVersion;
  final String? changelog;
  final String? updateUrl;
  final void Function(String sheetName, dynamic item) onEdit;
  final void Function(String sheetName) onAdd;
  final void Function(String sheetName, dynamic item) onDelete;
  final void Function(dynamic item) onPrintKuasa;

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

  Widget _buildActionBtn({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundColor: color,
        side: BorderSide(color: color ?? const Color(0xFF1769FF)),
      ),
      icon: Icon(icon, size: 16),
      label: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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

    return DefaultTabController(
      length: isAdmin ? 8 : 7,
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
          const SizedBox(height: 14),
          if (canAdd)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Desain',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Desain'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Cetak',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Percetakan'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Boutique',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Boutique'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Biro Jasa',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Biro Jasa'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Fashion',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Fashion'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        title: 'Tambah Surat',
                        icon: Icons.add,
                        onTap: () => widget.onAdd('Surat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          const SizedBox(height: 20),
          if (widget.role == 'admin' || widget.role == 'staff')
            _buildActionBtn(
              title: 'WA Broadcast',
              icon: Icons.send_rounded,
              color: const Color(0xFF16A34A),
              onTap: () => _openWABroadcast(),
            ),
          if (widget.role == 'admin' || widget.role == 'staff')
            const SizedBox(height: 20),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: 'Cari data di tab aktif...',
              prefixIcon: Icon(Icons.search_rounded),
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: StatTile(
                    value: '${widget.desain.length}',
                    label: 'Desain',
                    icon: Icons.language,
                    color: const Color(0xFF1769FF))),
            const SizedBox(width: 10),
            Expanded(
                child: StatTile(
                    value: '${widget.percetakan.length}',
                    label: 'Cetak',
                    icon: Icons.print,
                    color: const Color(0xFF6556D9))),
            const SizedBox(width: 10),
            Expanded(
                child: StatTile(
                    value: '${widget.boutique.length}',
                    label: 'Boutique',
                    icon: Icons.shopping_bag_outlined,
                    color: const Color(0xFFBE185D))),
            const SizedBox(width: 10),
            Expanded(
                child: StatTile(
                    value: '${widget.biroJasa.length}',
                    label: 'Jasa',
                    icon: Icons.directions_car,
                    color: const Color(0xFF0C9B77))),
          ]),
          const SizedBox(height: 26),
          Container(
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE7EBF2))),
            child: TabBar(
              isScrollable: true,
              tabs: [
                const Tab(text: 'Analytics'),
                const Tab(text: 'Desain'),
                const Tab(text: 'Cetak'),
                const Tab(text: 'Boutique'),
                const Tab(text: 'Fashion'),
                const Tab(text: 'Surat'),
                const Tab(text: 'Jasa'),
                if (isAdmin) const Tab(text: 'Users'),
              ],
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
            height: 360,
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
