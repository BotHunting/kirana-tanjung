import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'config.dart';
import 'kuasa.dart';
import 'design.dart';
import 'boutique.dart';
import 'fashion.dart';
import 'percetakan.dart';
import 'jasa.dart';
import 'catalog_widgets.dart';
import 'dashboard.dart';

void main() {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Optimasi RAM untuk HP Kentang: Batasi cache gambar (10MB max)
  // Default Flutter bisa mencapai 100MB+, memicu OOM (Out Of Memory)
  PaintingBinding.instance.imageCache.maximumSize = 50; // 50 items
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      10 * 1024 * 1024; // 10MB

  runApp(const NatalaStudioApp());
}

class NatalaStudioApp extends StatelessWidget {
  const NatalaStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1769FF),
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF7F9FC),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFFE6EBF2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFF1769FF), width: 2),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Natala Studio',
      theme: theme,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const apiUrl = AppConfig.databaseUrl;
  static const blue = Color(0xFF1769FF);
  static const ink = Color(0xFF172033);

  final data = <String, List<dynamic>>{
    'desain': [],
    'percetakan': [],
    'boutique': [],
    'fashion': [],
    'biroJasa': [],
    'surat': [],
    'pengaturan': [],
    'orders': [],
  };
  int selectedIndex = 0;
  bool showDashboard = false; // Dashboard dipindah ke AppBar, bukan bottom nav
  bool loading = true;
  String? errorMessage;
  bool loggedIn = false;
  String? userUsername;
  String? sessionToken;
  String? userName;
  String? userNik;
  String? userAlamat;
  String? userRole;
  String _webSearchQuery = '';
  String _searchCetakQuery = '';
  String _searchJasaQuery = '';
  String _currentVersion = AppConfig.appVersion;
  String? _latestVersion;
  String? _changelog;
  String? _updateUrl;

  int _logoClickCount = 0;
  DateTime? _lastLogoClickTime;

  void _onLogoTapped() {
    final now = DateTime.now();
    if (_lastLogoClickTime == null ||
        now.difference(_lastLogoClickTime!) > const Duration(seconds: 2)) {
      _logoClickCount = 1;
    } else {
      _logoClickCount++;
    }
    _lastLogoClickTime = now;
    setState(() => selectedIndex = 0);
    if (_logoClickCount >= 3) {
      _logoClickCount = 0;
      openLogin();
    }
  }

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final uri = Uri.parse('$apiUrl?action=getData').replace(queryParameters: {
        if (sessionToken != null && sessionToken!.isNotEmpty)
          'sessionToken': sessionToken!,
      });
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('Server mengembalikan status ${response.statusCode}.');
      }
      // Offload both parsing and normalization to the background isolate
      final processedData = await compute(_parseAndNormalize, response.body);
      if (!mounted) return;
      setState(() {
        data['desain'] = processedData['desain']!;
        data['percetakan'] = processedData['percetakan']!;
        data['boutique'] = processedData['boutique']!;
        data['fashion'] = processedData['fashion']!;
        data['biroJasa'] = processedData['biroJasa']!;
        data['surat'] = processedData['surat']!;
        data['pengaturan'] = processedData['pengaturan']!;
        data['orders'] = processedData['orders'] ?? [];
        loading = false;
      });
      AppConfig.applySiteConfigRows(processedData['pengaturan']);
      _checkAppUpdate();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        errorMessage = 'Data belum dapat dimuat. Periksa koneksi internet.';
      });
    } finally {
      FlutterNativeSplash.remove();
    }
  }

  Future<void> _checkAppUpdate() async {
    try {
      final currentVersion = kIsWeb
          ? AppConfig.appVersion
          : (await PackageInfo.fromPlatform()).version;
      final response = await http.get(
        Uri.parse(AppConfig.updateApiUrl),
        headers: {'Accept': 'application/vnd.github.v3+json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return;
      final releaseData = await compute(_parseJson, response.body);
      final changelog = releaseData['body']?.toString() ??
          'Pembaruan sistem dan optimalisasi performa.';
      final latestVersion = (releaseData['tag_name'] as String)
          .replaceAll(RegExp(r'[a-zA-Z]'), '')
          .trim();

      if (mounted) {
        setState(() {
          _currentVersion = currentVersion;
          _latestVersion = latestVersion;
          _changelog = changelog;
        });
      }

      if (_isVersionNewer(currentVersion, latestVersion)) {
        final assets = releaseData['assets'] as List<dynamic>;
        String downloadUrl = '';

        if (kIsWeb) {
          downloadUrl = Uri.base.toString();
        } else {
          final apkAsset = assets.firstWhere(
              (a) => a['name'].toString().endsWith('.apk'),
              orElse: () => null);
          if (apkAsset != null) {
            downloadUrl = apkAsset['browser_download_url'].toString();
          }
        }

        if (downloadUrl.isNotEmpty && mounted) {
          setState(() {
            _updateUrl = downloadUrl;
          });
          _showUpdateDialog(latestVersion, changelog, downloadUrl);
        }
      }
    } catch (_) {}
  }

  bool _isVersionNewer(String current, String latest) {
    List<int> currNodes =
        current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    List<int> lateNodes =
        latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < currNodes.length && i < lateNodes.length; i++) {
      if (lateNodes[i] > currNodes[i]) return true;
      if (currNodes[i] > lateNodes[i]) return false;
    }
    return lateNodes.length > currNodes.length;
  }

  void _showUpdateDialog(String version, String changelog, String url) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: blue, size: 28),
            const SizedBox(width: 12),
            Text('Update Tersedia (v$version)',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Catatan Pembaruan:',
                  style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold, fontSize: 12, color: ink)),
              const SizedBox(height: 6),
              MarkdownBody(
                data: changelog,
                styleSheet: MarkdownStyleSheet(
                  p: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                      height: 1.5),
                  strong: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Nanti',
                style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.bold)),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            },
            child: Text('Update Sekarang',
                style:
                    GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> openLogin() async {
    final result = await Navigator.of(context).push<LoginResult>(
      MaterialPageRoute(builder: (_) => const LoginPage(apiUrl: apiUrl)),
    );
    if (result == null || !mounted) return;
    setState(() {
      loggedIn = true;
      userUsername = result.username;
      sessionToken = result.sessionToken;
      userName = result.name;
      userNik = result.nik;
      userAlamat = result.alamat;
      userRole = result.role;
      // User role: hanya 2 tab (Beranda[0], Biro Jasa[1])
      // Staff/Admin: Dashboard dibuka via tombol AppBar (showDashboard)
      if (result.role == 'user') {
        selectedIndex = 1; // Biro Jasa — index 1 pada nav hasil filter user
      } else {
        showDashboard = true;
      }
    });
    // Muat ulang data dengan sessionToken agar role staff/admin mendapat
    // data penuh (bukan versi publik yang sudah di-mask).
    fetchData();
    _showMessage('Selamat datang, ${result.name}');
  }

  Future<bool> _sendData(
      String action, String sheetName, Map<String, String> values,
      {int? rowIndex}) async {
    try {
      final parameters = <String, String>{
        'action': action,
        'sheetName': sheetName,
        'username': userUsername ?? '',
        'sessionToken': sessionToken ?? '',
        ...values,
      };
      if (rowIndex != null) parameters['rowIndex'] = '$rowIndex';
      final response = await http
          .get(Uri.parse(apiUrl).replace(queryParameters: parameters))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('Server mengembalikan status ${response.statusCode}.');
      }
      final result = await compute(_parseJson, response.body);
      if (result['success'] == true) {
        await fetchData();
        _showMessage(result['message']?.toString() ?? 'Data diperbarui.');
        return true;
      }
      _showMessage(result['message']?.toString() ?? 'Data gagal diperbarui.');
    } catch (_) {
      _showMessage('Gagal memperbarui data. Periksa koneksi internet.');
    }
    return false;
  }

  Future<bool> updateData(
      String sheetName, int rowIndex, Map<String, String> values) {
    return _sendData('updateData', sheetName, values, rowIndex: rowIndex);
  }

  Future<bool> addData(String sheetName, Map<String, String> values) {
    return _sendData('addData', sheetName, values);
  }

  Future<bool> deleteData(String sheetName, int rowIndex) {
    return _sendData('deleteData', sheetName, {}, rowIndex: rowIndex);
  }

  void logout() {
    setState(() {
      loggedIn = false;
      userUsername = null;
      sessionToken = null;
      userName = null;
      userNik = null;
      userAlamat = null;
      userRole = null;
      selectedIndex = 0;
      showDashboard = false;
    });
    _showMessage('Anda sudah keluar dari dashboard.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _buildNavigationDestinations();
    final safeIndex = selectedIndex.clamp(0, destinations.length - 1);

    return Scaffold(
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
                ? _ErrorState(message: errorMessage!, onRetry: fetchData)
                : RepaintBoundary(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      switchInCurve: Curves.easeIn,
                      switchOutCurve: Curves.easeOut,
                      child: _buildSelectedPage(),
                    ),
                  ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: blue.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600);
        }),
        destinations: destinations,
      ),
    );
  }

  List<NavigationDestination> _buildNavigationDestinations() {
    // Bottom nav: ringkas, selaras kategori website, tanpa Dashboard
    final destinations = <NavigationDestination>[
      const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Beranda'),
      const NavigationDestination(
          icon: Icon(Icons.code_outlined),
          selectedIcon: Icon(Icons.code),
          label: 'IT & Web'),
      const NavigationDestination(
          icon: Icon(Icons.print_outlined),
          selectedIcon: Icon(Icons.print),
          label: 'Percetakan'),
      const NavigationDestination(
          icon: Icon(Icons.factory_outlined),
          selectedIcon: Icon(Icons.factory),
          label: 'Konveksi'),
      const NavigationDestination(
          icon: Icon(Icons.checkroom_outlined),
          selectedIcon: Icon(Icons.checkroom),
          label: 'Fashion'),
      const NavigationDestination(
          icon: Icon(Icons.business_outlined),
          selectedIcon: Icon(Icons.business),
          label: 'Biro Jasa'),
    ];

    // User role: hanya Beranda & Biro Jasa
    if (loggedIn && userRole == 'user') {
      return [
        destinations[0], // Beranda
        destinations[5], // Biro Jasa
      ];
    }

    // Admin & Staff: semua tab katalog (tanpa Dashboard di bottom nav)
    return destinations;
  }

  PreferredSizeWidget _buildAppBar() {
    final isAdminOrStaff = loggedIn && (userRole == 'admin' || userRole == 'staff');
    final showTracking = AppConfig.siteFlag('show_tracking_section');

    return AppBar(
      backgroundColor: const Color(0xFFF7F9FC),
      surfaceTintColor: Colors.transparent,
      titleSpacing: 16,
      title: GestureDetector(
        onTap: _onLogoTapped,
        behavior: HitTestBehavior.opaque,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: AppConfig.logoUrl,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => Image.asset(
                      'web/favicon.png',
                      width: 21,
                      height: 21,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(AppConfig.siteValue('brand_name', 'NATALA STUDIO'),
                          style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              color: ink,
                              fontSize: 15)),
                    ],
                  ),
                  Text(AppConfig.siteValue('brand_subtitle', 'by Kirana Tanjung'),
                      style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF8993A4),
                          fontSize: 9)),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        // Dashboard button (Admin/Staff only) — prominent in AppBar
        if (isAdminOrStaff)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tooltip(
              message: showDashboard ? 'Tutup Dashboard' : 'Buka Dashboard Admin',
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: showDashboard ? blue.withValues(alpha: 0.2) : blue,
                  foregroundColor: showDashboard ? blue : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: showDashboard ? const BorderSide(color: blue, width: 1.5) : BorderSide.none,
                ),
                onPressed: () => setState(() => showDashboard = !showDashboard),
                icon: const Icon(Icons.dashboard_rounded, size: 18),
                label: Text('Dashboard',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        // Lacak Berkas button (jika aktif) — untuk semua role login
        if (loggedIn && showTracking)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tooltip(
              message: 'Lacak Berkas KIR/SAMSAT',
              child: IconButton.filledTonal(
                onPressed: () {
                  // Biro Jasa: index 5 untuk staff/admin, index 1 untuk role 'user' (nav terfilter)
                  final target = (userRole == 'user') ? 1 : 5;
                  setState(() => selectedIndex = target);
                },
                icon: const Icon(Icons.local_shipping_outlined, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF0C9B77).withValues(alpha: 0.12),
                  foregroundColor: const Color(0xFF0C9B77),
                ),
              ),
            ),
          ),
        // Keranjang / Cart placeholder (future)
        // if (loggedIn) IconButton(icon: Icon(Icons.shopping_cart_outlined), onPressed: _openCart),
        IconButton(
            tooltip: 'Perbarui data',
            onPressed: loading ? null : fetchData,
            icon: const Icon(Icons.refresh_rounded)),
        if (loggedIn)
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: IconButton.filledTonal(
              tooltip: 'Keluar',
              onPressed: logout,
              icon: const Icon(Icons.logout_rounded),
            ),
          ),
      ],
    );
  }

  Widget _buildSelectedPage() {
    // Dashboard takes priority when shown via AppBar button
    if (showDashboard) {
      return AdminPage(
        name: userName ?? 'Admin',
        role: userRole ?? 'admin',
        username: userUsername ?? '',
        desain: data['desain']!,
        percetakan: data['percetakan']!,
        boutique: data['boutique']!,
        fashion: data['fashion']!,
        surat: data['surat']!,
        biroJasa: data['biroJasa']!,
        orders: data['orders']!,
        currentVersion: _currentVersion,
        latestVersion: _latestVersion,
        changelog: _changelog,
        updateUrl: _updateUrl,
        onEdit: (sheetName, item) => _showEditSheet(sheetName, item),
        onAdd: _showAddSheet,
        onDelete: _confirmDelete,
        onPrintKuasa: _showKuasaPreview,
        onUpdateOrder: (sheetName, rowIndex, values) => updateData(sheetName, rowIndex, values),
        onAddOrder: (sheetName, values) => addData(sheetName, values),
        onDeleteOrder: (sheetName, rowIndex) => deleteData(sheetName, rowIndex),
        onPrintKwitansi: (item) => _showKwitansiPreview(item),
        onRefresh: fetchData,
      );
    }

    // Filter biroJasa untuk user role: hanya data sendiri
    final filteredBiroJasa = (userRole == 'user' && userUsername != null)
        ? data['biroJasa']!
            .where((item) =>
                appValue(item, 'username', fallback: '').toLowerCase() ==
                userUsername!.toLowerCase())
            .toList()
        : data['biroJasa']!;

    // User role: hanya ada 2 tab (Beranda[0], Biro Jasa[5])
    // Staff & Admin: 6 tab katalog (Beranda[0], IT&Web[1], Percetakan[2], Konveksi[3], Fashion[4], BiroJasa[5])
    final isUserRole = loggedIn && userRole == 'user';

    switch (selectedIndex) {
      case 0:
        return _HomePage(
          desain: data['desain']!,
          percetakan: data['percetakan']!,
          boutique: data['boutique']!,
          fashion: data['fashion']!,
          surat: data['surat']!,
          biroJasa: data['biroJasa']!,
          onNavigate: (index) {
            // Role 'user' hanya punya 2 tab: 0=Beranda, 1=Biro Jasa.
            // Index di sini memakai penomoran tab staf (Biro Jasa=5).
            final target = isUserRole
                ? (index == 5 ? 1 : (index == 0 ? 0 : -1))
                : index;
            if (target < 0) return;
            setState(() => selectedIndex = target);
          },
        );
      case 1:
        // IT & Web
        return WebDesignView(
          items: data['desain']!.cast<Map<String, dynamic>>(),
          searchQuery: _webSearchQuery,
          onSearchChanged: (val) => setState(() => _webSearchQuery = val),
          catalogIconBuilder: (val) =>
              CatalogIcon(value: val, enableZoom: true),
        );
      case 2:
        // Percetakan
        return PercetakanView(
          items: data['percetakan']!.cast<Map<String, dynamic>>(),
          searchQuery: _searchCetakQuery,
          onSearchChanged: (val) => setState(() => _searchCetakQuery = val),
          catalogIconBuilder: (val) =>
              CatalogIcon(value: val, enableZoom: true),
          onChatPressed: (item) {
            final phone = appNormalisePhone(
                appValue(item, 'whatsapp', fallback: AppConfig.waPercetakan));
            final desc = appValue(item, 'deskripsi', fallback: 'Produk cetak');
            appOpenWhatsApp(
                phone, 'Halo, saya tertarik dengan layanan percetakan: $desc');
          },
        );
      case 3:
        // Konveksi (Boutique)
        return KonveksiView(
          items: data['boutique']!,
          onRefresh: fetchData,
        );
      case 4:
        // Fashion
        return FashionView(
          items: data['fashion']!,
          onRefresh: fetchData,
        );
      case 5:
        // Biro Jasa (termasuk Surat/Layanan)
        if (isUserRole) {
          return BiroJasaView(
            items: filteredBiroJasa.cast<Map<String, dynamic>>(),
            layananItems: data['surat']!.cast<Map<String, dynamic>>(),
            searchQuery: _searchJasaQuery,
            onSearchChanged: (val) => setState(() => _searchJasaQuery = val),
            onShowKuasa: _showKuasaPreview,
            isLoggedIn: loggedIn,
          );
        }
        return BiroJasaView(
          items: filteredBiroJasa.cast<Map<String, dynamic>>(),
          layananItems: data['surat']!.cast<Map<String, dynamic>>(),
          searchQuery: _searchJasaQuery,
          onSearchChanged: (val) => setState(() => _searchJasaQuery = val),
          onShowKuasa: _showKuasaPreview,
          isLoggedIn: loggedIn,
        );
      default:
        return _HomePage(
          desain: data['desain']!,
          percetakan: data['percetakan']!,
          boutique: data['boutique']!,
          fashion: data['fashion']!,
          surat: data['surat']!,
          biroJasa: data['biroJasa']!,
          onNavigate: (index) {
            final target = isUserRole
                ? (index == 5 ? 1 : (index == 0 ? 0 : -1))
                : index;
            if (target < 0) return;
            setState(() => selectedIndex = target);
          },
        );
    }
  }

  Future<void> _showEditSheet(String sheetName, dynamic item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditDataSheet(
        sheetName: sheetName,
        item: item,
        isNew: false,
        onSave: (values) => updateData(
          sheetName,
          int.tryParse(appValue(item, 'row_index')) ?? 0,
          values,
        ),
      ),
    );
  }

  Future<void> _showAddSheet(String sheetName) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditDataSheet(
        sheetName: sheetName,
        item: const <String, String>{},
        isNew: true,
        onSave: (values) => addData(sheetName, values),
      ),
    );
  }

  Future<void> _confirmDelete(String sheetName, dynamic item) async {
    final title = sheetName == 'Biro Jasa'
        ? appValue(item, 'nomor_kendaraan', fallback: 'data ini')
        : sheetName == 'Boutique' ||
                sheetName == 'Fashion' ||
                sheetName == 'Surat'
            ? appValue(item, 'judul', fallback: 'data ini')
            : appValue(item, sheetName == 'Desain' ? 'nama' : 'deskripsi',
                fallback: 'data ini');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus data?'),
        content: Text('Data "$title" akan dihapus permanen dari Spreadsheet.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal')),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await deleteData(
          sheetName, int.tryParse(appValue(item, 'row_index')) ?? 0);
    }
  }

  Future<void> _showKuasaPreview(dynamic item) async {
    final name = appValue(item, 'nama', fallback: '-');
    final number = appValue(item, 'nomor_kendaraan', fallback: '-');
    final vehicle =
        '${appValue(item, 'merek', fallback: '-')} / ${appValue(item, 'type', fallback: '-')}';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Surat Kuasa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pratinjau data kendaraan',
                style: TextStyle(color: Color(0xFF8993A4), fontSize: 12)),
            const SizedBox(height: 16),
            InfoLine(label: 'Nama', value: name),
            InfoLine(label: 'Nomor Uji', value: number),
            InfoLine(label: 'Merk / Type', value: vehicle),
            InfoLine(
                label: 'Tanggal',
                value: appFormatDate(DateTime.now().toIso8601String())),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup')),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context); // Tutup modal ringkasan
              showDialog(
                context: context,
                builder: (context) => ModalKuasaViewer(
                  item: item as Map<String, dynamic>,
                  penerimaNama: userName ?? 'MOHAMMAD SYAHRI',
                  penerimaNik: userNik ?? '9203015308670001',
                  penerimaAlamat: userAlamat ??
                      'Jl. Ky Syahlan 1 No. 7, Ds. Manyarejo, Kec. Manyar, Kab. Gresik',
                ),
              );
            },
            icon: const Icon(Icons.print_outlined),
            label: const Text('Buka untuk Cetak'),
          ),
        ],
      ),
    );
  }

  Future<void> _showKwitansiPreview(dynamic item) async {
    final orderId = appValue(item, 'order_id', fallback: '-');
    final nama = appValue(item, 'nama_pemesan', fallback: '-');
    final phone = appValue(item, 'no_wa_pemesan', fallback: '-');
    final divisi = appValue(item, 'divisi', fallback: '-');
    final picId = appValue(item, 'pic_id', fallback: '-');
    final produk = appValue(item, 'produk_jasa', fallback: '-');
    final varian = appValue(item, 'varian', fallback: '');
    final qty = appValue(item, 'qty', fallback: '1');
    final total = AppConfig.formatCurrency(appValue(item, 'total_estimasi', fallback: '0'));
    final status = appValue(item, 'status_order', fallback: 'BARU');
    final catatan = appValue(item, 'catatan', fallback: '');
    final timestamp = appValue(item, 'timestamp', fallback: '');
    final tgl = timestamp.isNotEmpty ? appFormatDate(timestamp) : appFormatDate(DateTime.now().toIso8601String());

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Kwitansi - $orderId', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Natala Studio (by Kirana Tanjung)', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 4),
              Text('Kwitansi Pembayaran', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF8993A4))),
              const Divider(height: 20),
              _KwitansiRow(label: 'No. Order', value: orderId),
              _KwitansiRow(label: 'Tanggal', value: tgl),
              _KwitansiRow(label: 'Divisi', value: divisi),
              _KwitansiRow(label: 'PIC', value: picId),
              const SizedBox(height: 8),
              Text('Pemesan', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 12)),
              _KwitansiRow(label: 'Nama', value: nama),
              _KwitansiRow(label: 'WhatsApp', value: phone),
              const SizedBox(height: 8),
              Text('Rincian', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 12)),
              _KwitansiRow(label: 'Produk/Jasa', value: produk),
              if (varian.isNotEmpty) _KwitansiRow(label: 'Varian', value: varian),
              _KwitansiRow(label: 'Kuantitas', value: qty),
              _KwitansiRow(label: 'Total', value: total, isTotal: true),
              if (catatan.isNotEmpty) ...[
                const SizedBox(height: 8),
                _KwitansiRow(label: 'Catatan', value: catatan),
              ],
              const SizedBox(height: 8),
              _KwitansiRow(label: 'Status', value: status),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Tutup')),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openWhatsAppForKwitansi(item);
            },
            icon: const Icon(Icons.chat_outlined, size: 16),
            label: const Text('Kirim WA'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _generateAndSharePdf(item);
            },
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('Cetak/Share PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _openWhatsAppForKwitansi(dynamic item) async {
    final phone = appNormalisePhone(appValue(item, 'no_wa_pemesan'));
    final nama = appValue(item, 'nama_pemesan', fallback: 'Bapak/Ibu');
    final orderId = appValue(item, 'order_id', fallback: '-');
    final produk = appValue(item, 'produk_jasa', fallback: 'produk/jasa');
    final total = AppConfig.formatCurrency(appValue(item, 'total_estimasi', fallback: '0'));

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
        '📋 *Kwitansi Order:*\n'
        '• Order ID: $orderId\n'
        '• Produk/Jasa: $produk\n'
        '• Total: $total\n\n'
        'Pembayaran telah kami terima. Terima kasih!\n\n'
        'Salam,\nTim Natala Studio';

    final uri = AppConfig.getWaUrl(phone, message);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Buat kwitansi PDF lokal (package:pdf + printing) lalu share/cetak.
  /// Tidak bergantung endpoint backend — aman dipakai offline.
  Future<void> _generateAndSharePdf(dynamic item) async {
    try {
      final orderId = appValue(item, 'order_id', fallback: '-');
      final nama = appValue(item, 'nama_pemesan', fallback: '-');
      final phone = appValue(item, 'no_wa_pemesan', fallback: '-');
      final divisi = appValue(item, 'divisi', fallback: '-');
      final picId = appValue(item, 'pic_id', fallback: '-');
      final produk = appValue(item, 'produk_jasa', fallback: '-');
      final varian = appValue(item, 'varian');
      final qty = appValue(item, 'qty', fallback: '1');
      final total = AppConfig.formatCurrency(
          appValue(item, 'total_estimasi', fallback: '0'));
      final status = appValue(item, 'status_order', fallback: 'BARU');
      final catatan = appValue(item, 'catatan');
      final timestamp = appValue(item, 'timestamp');
      final tgl = timestamp.isNotEmpty
          ? appFormatDate(timestamp)
          : appFormatDate(DateTime.now().toIso8601String());
      final brand =
          AppConfig.siteValue('brand_name', 'NATALA STUDIO').toUpperCase();

      pw.Widget row(String label, String value,
          {bool bold = false, bool total = false}) {
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label,
                  style: pw.TextStyle(
                      fontSize: total ? 11 : 9,
                      fontWeight: bold || total
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal)),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Text(value,
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                        fontSize: total ? 12 : 9,
                        fontWeight: bold || total
                            ? pw.FontWeight.bold
                            : pw.FontWeight.normal)),
              ),
            ],
          ),
        );
      }

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(48),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(brand,
                      style: const pw.TextStyle(
                          fontSize: 16, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Center(
                  child: pw.Text('by Kirana Tanjung',
                      style: const pw.TextStyle(fontSize: 9)),
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text('KWITANSI',
                      style: const pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold)),
                ),
                pw.Divider(height: 20),
                row('No. Order', orderId),
                row('Tanggal', tgl),
                row('Divisi', divisi),
                row('PIC', picId),
                row('Status', status),
                pw.SizedBox(height: 10),
                pw.Text('Pemesan',
                    style: const pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold)),
                row('Nama', nama),
                row('WhatsApp', phone),
                pw.SizedBox(height: 10),
                pw.Text('Rincian',
                    style: const pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold)),
                row('Produk/Jasa', produk),
                if (varian.isNotEmpty) row('Varian', varian),
                row('Kuantitas', qty),
                row('Total', total, bold: true, total: true),
                if (catatan.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  row('Catatan', catatan),
                ],
                pw.Spacer(),
                pw.Divider(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Hormat kami,',
                        style: const pw.TextStyle(fontSize: 9)),
                    pw.Text('Penerima,',
                        style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
                pw.SizedBox(height: 40),
                pw.Center(
                  child: pw.Text(
                    'Dokumen ini dicetak dari aplikasi Natala Studio',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            );
          },
        ),
      );

      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: 'Kwitansi_$orderId.pdf',
      );
      if (mounted) {
        _showMessage('Kwitansi PDF dibagikan.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal membuat PDF kwitansi: $e');
      }
    }
  }
}

/// Item katalog ringkas untuk grid marketplace.
class _CatItem {
  const _CatItem(this.item, this.divisi, this.tab, this.key);
  final Map<String, dynamic> item;
  final String divisi;
  final int tab;
  final String key;
}

class _HomePage extends StatefulWidget {
  const _HomePage(
      {required this.desain,
      required this.percetakan,
      required this.boutique,
      required this.fashion,
      required this.surat,
      required this.biroJasa,
      required this.onNavigate});

  final List<dynamic> desain;
  final List<dynamic> percetakan;
  final List<dynamic> boutique;
  final List<dynamic> fashion;
  final List<dynamic> surat;
  final List<dynamic> biroJasa;
  final ValueChanged<int> onNavigate;

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  static const _cats = [
    ('semua', 'Semua'),
    ('it', 'IT & Web'),
    ('percetakan', 'Percetakan'),
    ('konveksi', 'Konveksi'),
    ('fashion', 'Fashion'),
    ('surat', 'Surat & Biro Jasa'),
  ];
  static const _sorts = [
    ('terbaru', 'Terbaru'),
    ('termurah', 'Termurah'),
    ('termahal', 'Termahal'),
    ('diskon', 'Diskon'),
  ];

  String _query = '';
  String _category = 'semua';
  String _sort = 'terbaru';

  List<_CatItem> get _catalog {
    final items = <_CatItem>[];
    void add(List<dynamic> rows, String divisi, int tab, String key) {
      for (final e in rows) {
        if (e is Map) {
          items.add(_CatItem(Map<String, dynamic>.from(e), divisi, tab, key));
        }
      }
    }

    add(widget.desain, 'IT & Web', 1, 'it');
    add(widget.boutique, 'Konveksi & Boutique', 3, 'konveksi');
    add(widget.fashion, 'Fashion Ready', 4, 'fashion');
    add(widget.percetakan, 'Percetakan', 2, 'percetakan');
    add(widget.surat, 'Surat & Biro Jasa', 5, 'surat');
    return items;
  }

  bool _matches(_CatItem c) {
    if (_category != 'semua' && c.key != _category) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final it = c.item;
    final hay =
        '${it['judul']} ${it['nama']} ${it['deskripsi']} ${it['kategori']} ${it['tag']}'
            .toLowerCase();
    return hay.contains(q);
  }

  int _compare(_CatItem a, _CatItem b) {
    final ha = AppConfig.hargaAkhir(a.item['harga'], a.item['diskon']);
    final hb = AppConfig.hargaAkhir(b.item['harga'], b.item['diskon']);
    switch (_sort) {
      case 'termurah':
        return ha.compareTo(hb);
      case 'termahal':
        return hb.compareTo(ha);
      case 'diskon':
        final da = AppConfig.diskonPct(a.item['diskon']);
        final db = AppConfig.diskonPct(b.item['diskon']);
        if ((da > 0) != (db > 0)) return db.compareTo(da);
        return db.compareTo(da);
      default:
        return 0;
    }
  }

  List<_CatItem> _visibleItems() {
    final list = _catalog.where(_matches).toList();
    if (_sort != 'terbaru') list.sort(_compare);
    return list;
  }

  static const _sectionOrder = [
    ('it', 'IT & Web', 1),
    ('percetakan', 'Percetakan', 2),
    ('konveksi', 'Konveksi & Boutique', 3),
    ('fashion', 'Fashion Ready', 4),
    ('surat', 'Surat & Biro Jasa', 5),
  ];

  String _waFallbackFor(String divisi) {
    switch (divisi) {
      case 'Percetakan':
        return AppConfig.waPercetakan;
      case 'Konveksi & Boutique':
      case 'Fashion Ready':
        return AppConfig.waBoutique;
      case 'Surat & Biro Jasa':
        return AppConfig.waBiroJasa;
      default:
        return AppConfig.waDesainSistem;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleItems();
    final showSections = _category == 'semua' && _query.trim().isEmpty;
    final trackingOn = AppConfig.siteFlag('show_tracking_section');

    return Column(
      children: [
        // ===== Search bar ringkas (pola marketplace) =====
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari produk, jasa, atau no. kendaraan...',
              hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: const Color(0xFF94A3B8)),
              prefixIcon:
                  const Icon(Icons.search, color: Color(0xFF64748B), size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () =>
                          setState(() => _query = ''),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
        ),

        // ===== Hero promo compact =====
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: _CompactHero(onExplore: () => widget.onNavigate(1)),
        ),

        // ===== Strip statistik ringkas =====
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            children: [
              _statPill('${widget.desain.length}', 'Desain',
                  Icons.language, const Color(0xFF1769FF)),
              _statPill('${widget.percetakan.length}', 'Cetak', Icons.print,
                  const Color(0xFF6556D9)),
              _statPill('${widget.boutique.length + widget.fashion.length}',
                  'Kostum', Icons.checkroom_outlined,
                  const Color(0xFFBE185D)),
              if (trackingOn)
                _statPill('${widget.biroJasa.length}', 'Berkas',
                    Icons.directions_car_outlined, const Color(0xFF0C9B77)),
            ],
          ),
        ),

        // ===== Kategori chips =====
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            itemCount: _cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final (key, label) = _cats[i];
              final sel = _category == key;
              return GestureDetector(
                onTap: () => setState(() => _category = key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF1769FF) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: sel
                            ? const Color(0xFF1769FF)
                            : const Color(0xFFE2E8F0)),
                  ),
                  child: Text(label,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel
                              ? Colors.white
                              : const Color(0xFF475569))),
                ),
              );
            },
          ),
        ),

        // ===== Sort chips =====
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
            itemCount: _sorts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final (key, label) = _sorts[i];
              final sel = _sort == key;
              return GestureDetector(
                onTap: () => setState(() => _sort = key),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: sel
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(label,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: sel
                              ? Colors.white
                              : const Color(0xFF64748B))),
                ),
              );
            },
          ),
        ),

        // ===== Body: sections (Semua) atau grid flat =====
        Expanded(
          child: showSections
              ? _buildSections(visible, trackingOn)
              : _buildGrid(visible),
        ),
      ],
    );
  }

  Widget _statPill(String value, String label, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EBF2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(value,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF172033))),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8993A4))),
        ],
      ),
    );
  }

  Widget _buildSections(List<_CatItem> visible, bool trackingOn) {
    return ListView(
      key: const ValueKey('home-sections'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
      children: [
        for (final (key, label, tab) in _sectionOrder)
          Builder(builder: (_) {
            final sectionItems =
                visible.where((c) => c.key == key).take(4).toList();
            if (sectionItems.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF172033))),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigate(tab),
                      child: Text('Lihat Semua',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1769FF))),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.62,
                  children: [
                    for (final c in sectionItems)
                      _MarketCard(
                        cat: c,
                        waFallback: _waFallbackFor(c.divisi),
                        onTap: () => _showItemDetail(context, c),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
            );
          }),
        if (trackingOn) ...[
          Row(
            children: [
              Expanded(
                child: Text('Lacak Berkas',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF172033))),
              ),
              GestureDetector(
                onTap: () => widget.onNavigate(5),
                child: Text('Lacak Sekarang',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0C9B77))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EBF2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.directions_car_outlined,
                      color: Color(0xFF0C9B77), size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pantau status KIR, SAMSAT & Rekomendasi',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF172033))),
                      Text('${widget.biroJasa.length} berkas tercatat',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              color: const Color(0xFF8993A4))),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => widget.onNavigate(5),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Bottom sheet detail produk — tap kartu mana pun membuka ini.
  void _showItemDetail(BuildContext context, _CatItem c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemDetailSheet(
        cat: c,
        waFallback: _waFallbackFor(c.divisi),
        onOpenTab: () {
          Navigator.of(context).pop();
          widget.onNavigate(c.tab);
        },
      ),
    );
  }

  Widget _buildGrid(List<_CatItem> visible) {
    if (visible.isEmpty) {
      return Center(
        child: Text('Tidak ada produk ditemukan',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: const Color(0xFF94A3B8))),
      );
    }
    return GridView.builder(
      key: const ValueKey('home-grid'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.62,
      ),
      itemCount: visible.length,
      itemBuilder: (_, i) {
        final c = visible[i];
        return _MarketCard(
          cat: c,
          waFallback: _waFallbackFor(c.divisi),
          onTap: () => _showItemDetail(context, c),
        );
      },
    );
  }
}

/// URL thumbnail katalog ternormalisasi (Google Drive → uc?export=view).
String _catalogImageUrl(Map<String, dynamic> item) {
  for (final k in const ['gambar_url', 'linkgambar', 'ikon']) {
    final v = (item[k] ?? '').toString().trim();
    if (v.isNotEmpty) return _formatImageUrl(v);
  }
  return '';
}

/// Buka WhatsApp untuk item katalog: pakai `wa_url` valid, else wa.me fallback.
Future<void> _openItemWhatsApp(
    Map<String, dynamic> item, String waFallback) async {
  final waUrlValue = (item['wa_url'] ?? '').toString().trim();
  if (AppConfig.isHttpUrl(waUrlValue)) {
    final uri = Uri.tryParse(waUrlValue);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
  }
  final title = (item['judul'] ?? item['nama'] ?? 'produk').toString();
  final diskon = AppConfig.diskonPct(item['diskon']);
  final hargaTampil = diskon > 0
      ? '${AppConfig.formatCurrency('${AppConfig.hargaAkhir(item['harga'], item['diskon'])}')} (diskon $diskon%)'
      : AppConfig.formatCurrency('${item['harga']}');
  final message =
      'Halo, saya tertarik dengan:\n\n• *Produk*: $title\n• *Harga*: $hargaTampil\n\nMohon info selengkapnya.';
  final uri = AppConfig.getWaUrl(waFallback, message);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Kartu produk gaya marketplace: thumbnail seragam + badge diskon/stok
/// di sudut gambar, judul 2 baris, harga final, varian/estimasi, aksi WA/Shopee.
class _MarketCard extends StatelessWidget {
  const _MarketCard(
      {required this.cat, required this.waFallback, required this.onTap});

  final _CatItem cat;
  final String waFallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = cat.item;
    final title = (item['judul'] ?? item['nama'] ?? item['deskripsi'] ?? 'Item')
        .toString();
    final imageUrl = _catalogImageUrl(item);
    final diskon = AppConfig.diskonPct(item['diskon']);
    final estimasi = (item['estimasi'] ?? '').toString();
    final minOrder = (item['min_order'] ?? '').toString();
    final meta = estimasi.isNotEmpty
        ? 'Estimasi: $estimasi'
        : minOrder.isNotEmpty
            ? 'Min. $minOrder'
            : '';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail + badge sudut
            AspectRatio(
              aspectRatio: 1.3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl.isEmpty
                      ? Container(
                          color: const Color(0xFFEFF6FF),
                          child: const Icon(Icons.storefront_outlined,
                              color: Color(0xFF1769FF), size: 30),
                        )
                      : CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          memCacheWidth: 400,
                          placeholder: (_, __) => Container(
                              color: const Color(0xFFF1F5F9),
                              child: const Center(
                                  child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2)))),
                          errorWidget: (_, __, ___) => Container(
                            color: const Color(0xFFEFF6FF),
                            child: const Icon(Icons.broken_image_outlined,
                                color: Color(0xFF94A3B8), size: 26),
                          ),
                        ),
                  if (diskon > 0)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5484D),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('-$diskon%',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                    ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: StockBadge(status: item['status'], item: item),
                  ),
                ],
              ),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF172033),
                            height: 1.25)),
                    const SizedBox(height: 3),
                    PriceTag(item: item, fontSize: 11),
                    if ((item['varian'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      VarianChip(value: item['varian']),
                    ] else if (meta.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8))),
                    ],
                    const Spacer(),
                    CatalogActionButtons(
                      item: item,
                      onFallbackWa: () =>
                          _openItemWhatsApp(cat.item, waFallback),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet detail produk: gambar, harga/diskon, varian, deskripsi,
/// tombol Shopee/WA, dan aksi "Buka di tab divisi".
class _ItemDetailSheet extends StatelessWidget {
  const _ItemDetailSheet({
    required this.cat,
    required this.waFallback,
    required this.onOpenTab,
  });

  final _CatItem cat;
  final String waFallback;
  final VoidCallback onOpenTab;

  @override
  Widget build(BuildContext context) {
    final item = cat.item;
    final title =
        (item['judul'] ?? item['nama'] ?? item['deskripsi'] ?? 'Item')
            .toString();
    final imageUrl = _catalogImageUrl(item);
    final diskon = AppConfig.diskonPct(item['diskon']);
    final deskripsi = (item['deskripsi'] ?? '').toString().trim();
    final kategori = (item['kategori'] ?? '').toString().trim();
    final estimasi = (item['estimasi'] ?? '').toString().trim();
    final minOrder = (item['min_order'] ?? '').toString().trim();

    Widget metaChip(IconData icon, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF64748B)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF475569))),
            ),
          ],
        ),
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Gambar + badge
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          imageUrl.isEmpty
                              ? Container(
                                  color: const Color(0xFFEFF6FF),
                                  child: const Icon(
                                      Icons.storefront_outlined,
                                      color: Color(0xFF1769FF),
                                      size: 40),
                                )
                              : CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 800,
                                  placeholder: (_, __) => Container(
                                      color: const Color(0xFFF1F5F9),
                                      child: const Center(
                                          child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2)))),
                                  errorWidget: (_, __, ___) => Container(
                                    color: const Color(0xFFEFF6FF),
                                    child: const Icon(
                                        Icons.broken_image_outlined,
                                        color: Color(0xFF94A3B8),
                                        size: 32),
                                  ),
                                ),
                          if (diskon > 0)
                            Positioned(
                              left: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5484D),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('-$diskon%',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                              ),
                            ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: StockBadge(
                                status: item['status'], item: item),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Divisi + judul
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(cat.divisi,
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF4338CA))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(title,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF172033),
                          height: 1.3)),
                  const SizedBox(height: 8),
                  PriceTag(item: item, fontSize: 16),
                  const SizedBox(height: 10),
                  // Meta chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (kategori.isNotEmpty)
                        metaChip(Icons.category_outlined, kategori),
                      if (estimasi.isNotEmpty)
                        metaChip(Icons.schedule_outlined,
                            'Estimasi: $estimasi'),
                      if (minOrder.isNotEmpty)
                        metaChip(Icons.inventory_2_outlined,
                            'Min. order: $minOrder'),
                    ],
                  ),
                  if ((item['varian'] ?? '').toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    VarianChip(value: item['varian']),
                  ],
                  if (deskripsi.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Deskripsi',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF172033))),
                    const SizedBox(height: 4),
                    Text(deskripsi,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            height: 1.5,
                            color: const Color(0xFF475569))),
                  ],
                  const SizedBox(height: 16),
                  // Aksi
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onOpenTab,
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text('Buka di ${cat.divisi}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CatalogActionButtons(
                        item: item,
                        onFallbackWa: () =>
                            _openItemWhatsApp(item, waFallback),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero promo compact satu baris — teks dari sheet Pengaturan (siteConfig).
class _CompactHero extends StatelessWidget {
  const _CompactHero({required this.onExplore});
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final promo = AppConfig.siteValue('promo_text');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12213C), Color(0xFF1E3A8A)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    AppConfig.siteValue('hero_title',
                        'Solusi digital & administrasi kendaraan.'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                if (promo.isNotEmpty ||
                    AppConfig.siteValue('hero_subtitle').isNotEmpty)
                  Text(
                      promo.isNotEmpty
                          ? promo
                          : AppConfig.siteValue('hero_subtitle',
                              'Transformasi bisnis & dokumen kendaraan.'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFFB8C3D6), fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: onExplore,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Jelajah',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile(
      {super.key,
      required this.value,
      required this.label,
      required this.icon,
      required this.color});
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE7EBF2))),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF172033))),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF8993A4),
                      fontWeight: FontWeight.w600)),
            )
          ]));
}

class CatalogIcon extends StatelessWidget {
  const CatalogIcon({
    super.key,
    required this.value,
    this.status,
    this.enableZoom = false,
    this.size = 52.0, // Parameter ukuran yang fleksibel
  });

  final String value;
  final String? status;
  final bool enableZoom;
  final double size;

  @override
  Widget build(BuildContext context) {
    // 1. Rewrite URL using helper for Google Drive optimization
    String url = _formatImageUrl(value);
    if (url.isEmpty) {
      return IconBadge(
          icon: Icons.help_outline, color: Colors.grey, size: size);
    }

    // 2. Fix protocol-relative URLs (e.g. //example.com)
    if (url.startsWith('//')) url = 'https:$url';

    // Browser-like headers to bypass User-Agent blocking from servers like WordPress
    const requestHeaders = {
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      'Accept':
          'image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8',
    };

    // Broad detection for URLs, Data URIs, and common image/media extensions
    final isImage = RegExp(
      r'(^https?://)|' // Network protocols
      r'(^data:image/)|' // Base64 images
      r'(\.(png|jpe?g|gif|webp|bmp|svg|webm|heic|avif)(\?.*)?$)', // Common extensions with optional query params
      caseSensitive: false,
    ).hasMatch(url);

    Color borderColor = Colors.transparent;
    if (status != null) {
      final s = status!.toUpperCase();
      if (s == 'SELESAI' || s == 'AKTIF') {
        borderColor = const Color(0xFF0C9B77);
      }
      if (s == 'ON PROCESS') {
        borderColor = const Color(0xFF1769FF);
      }
      if (s == 'DITOLAK' || s == 'DIARSIPKAN') {
        borderColor = const Color(0xFFE5484D);
      }
    }

    Widget content;
    if (isImage && url.startsWith('http')) {
      // Bypass CachedNetworkImage on Web to avoid CORS XHR blocks
      if (kIsWeb) {
        content = GestureDetector(
          onTap: enableZoom ? () => _showZoomDialog(context, url) : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              headers: requestHeaders,
              errorBuilder: (context, error, stackTrace) => IconBadge(
                  icon: Icons.broken_image_outlined,
                  color: const Color(0xFF6556D9),
                  size: size * 0.4),
            ),
          ),
        );
      } else {
        content = GestureDetector(
          onTap: enableZoom ? () => _showZoomDialog(context, url) : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: CachedNetworkImage(
              imageUrl: url,
              width: size,
              height: size,
              memCacheWidth: (size * 3).toInt(), // Optimasi memori dinamis
              httpHeaders: requestHeaders,
              fit: BoxFit.cover,
              placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
              errorWidget: (context, url, error) => IconBadge(
                  icon: Icons.broken_image_outlined,
                  color: const Color(0xFF6556D9),
                  size: size),
            ),
          ),
        );
      }
    } else {
      final iconName = url.toLowerCase().replaceFirst(RegExp(r'^fa-'), '');
      content = IconBadge(
          icon: _fontAwesomeIcon(iconName),
          color: const Color(0xFF6556D9),
          size: size);
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 2),
      ),
      padding: const EdgeInsets.all(2),
      child: content,
    );
  }

  void _showZoomDialog(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              clipBehavior: Clip.none,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
            IconButton.filled(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

/// Utility to convert Google Drive URLs to reliable thumbnail endpoints
String _formatImageUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return '';
  final regExp = RegExp(r'(?:id=|\/d\/|\/file\/d\/)([\w-]+)');
  final match = regExp.firstMatch(trimmed);
  if (match != null) {
    // Using sz=w500 for optimized quality and bypass CORS/Direct load issues
    return 'https://drive.google.com/thumbnail?id=${match.group(1)}&sz=w500';
  }
  return trimmed;
}

IconData _fontAwesomeIcon(String value) {
  switch (value) {
    case 'print':
      return Icons.print;
    case 'image':
      return Icons.image_outlined;
    case 'tag':
      return Icons.sell_outlined;
    case 'file-pdf':
      return Icons.picture_as_pdf_outlined;
    case 'id-card':
      return Icons.badge_outlined;
    case 'book':
      return Icons.menu_book_outlined;
    case 'camera':
      return Icons.camera_alt_outlined;
    case 'shopping-cart':
      return Icons.shopping_cart_outlined;
    case 'star':
      return Icons.star_border_rounded;
    case 'heart':
      return Icons.favorite_border_rounded;
    case 'user':
      return Icons.person_outline_rounded;
    case 'envelope':
      return Icons.mail_outline_rounded;
    case 'map-marker':
      return Icons.location_on_outlined;
    default:
      return Icons.local_offer_outlined;
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge(
      {super.key, required this.icon, required this.color, this.size = 42.0});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(size * 0.33)),
      child: Icon(icon, color: color, size: size * 0.48));
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(9)),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 9, fontWeight: FontWeight.w800)));
}

class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 72,
            child: Text(label,
                style:
                    const TextStyle(color: Color(0xFF99A2B1), fontSize: 10))),
        Expanded(
            child: Text(value.isEmpty ? '-' : value,
                style: const TextStyle(
                    color: Color(0xFF495466),
                    fontSize: 11,
                    fontWeight: FontWeight.w700)))
      ]));
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Center(
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8993A4), fontSize: 12))));
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded,
                size: 42, color: Color(0xFF8993A4)),
            const SizedBox(height: 14),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF667085))),
            const SizedBox(height: 18),
            OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'))
          ])));
}

class LoginResult {
  const LoginResult({
    required this.username,
    this.sessionToken = '',
    required this.name,
    required this.nik,
    required this.alamat,
    required this.role,
  });
  final String username;
  final String sessionToken;
  final String name;
  final String nik;
  final String alamat;
  final String role;
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.apiUrl});
  final String apiUrl;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool submitting = false;
  String? error;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (usernameController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      setState(() => error = 'Username dan password wajib diisi.');
      return;
    }
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      final loginUri = Uri.parse(widget.apiUrl).replace(queryParameters: {
        'action': 'login',
        'username': usernameController.text.trim(),
        'password': passwordController.text,
      });
      final response =
          await http.get(loginUri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('Server mengembalikan status ${response.statusCode}.');
      }
      final result = await compute(_parseJson, response.body);
      if (!mounted) return;
      if (result['success'] == true) {
        Navigator.pop(
            context,
            LoginResult(
              username: (result['username'] ?? usernameController.text.trim())
                  .toString(),
              sessionToken: (result['sessionToken'] ?? '').toString(),
              name: (result['nama'] ?? usernameController.text).toString(),
              nik: (result['nik'] ?? '').toString(),
              alamat: (result['alamat'] ?? '').toString(),
              role: (result['role'] ?? 'user').toString().toLowerCase(),
            ));
      } else {
        setState(() {
          submitting = false;
          error = (result['message'] ?? 'Login ditolak.').toString();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          submitting = false;
          error = 'Login gagal. Periksa koneksi internet.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Login Admin')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 30),
        Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
                color: const Color(0xFFE8F0FF),
                borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.lock_outline_rounded,
                color: Color(0xFF1769FF), size: 30)),
        const SizedBox(height: 22),
        const Text('Portal Dashboard',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Kelola data project, percetakan, dan biro jasa.',
            style: TextStyle(color: Color(0xFF8993A4), fontSize: 13)),
        const SizedBox(height: 30),
        TextField(
            controller: usernameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
                labelText: 'Username',
                prefixIcon: Icon(Icons.person_outline_rounded))),
        const SizedBox(height: 14),
        TextField(
            controller: passwordController,
            obscureText: true,
            onSubmitted: (_) => submit(),
            decoration: const InputDecoration(
                labelText: 'Password', prefixIcon: Icon(Icons.key_outlined))),
        if (error != null)
          Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12))),
        const SizedBox(height: 22),
        FilledButton(
            onPressed: submitting ? null : submit,
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Masuk ke Dashboard')))
      ]));
}

bool appSearches(dynamic item, String query, List<String> keys) {
  if (query.trim().isEmpty) return true;
  final text = keys.map((key) => appValue(item, key)).join(' ').toLowerCase();
  return text.contains(query.trim().toLowerCase());
}

String appValue(dynamic item, String key, {String fallback = ''}) {
  if (item is Map &&
      item[key] != null &&
      item[key].toString().trim().isNotEmpty) {
    return item[key].toString();
  }
  return fallback;
}

List<dynamic> _normaliseRows(dynamic rawRows, List<String> fields) {
  if (rawRows is! List) return <dynamic>[];
  return rawRows.whereType<Map>().map((row) {
    return <String, dynamic>{
      'row_index': row['row_index']?.toString() ?? '',
      for (final field in fields) field: row[field]?.toString() ?? '',
    };
  }).toList();
}

String appFormatDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
}

String appNormalisePhone(String value) {
  var phone = value.replaceAll(RegExp(r'\D'), '');
  if (phone.startsWith('0')) phone = '62${phone.substring(1)}';
  if (phone.startsWith('8')) phone = '62$phone';
  return phone;
}

Future<void> appOpenWhatsApp(String phone, String message) async {
  if (phone.isEmpty) return;
  final uri =
      Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> appOpenUrl(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null || !uri.hasScheme) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Top-level function for background JSON parsing using Isolates via compute()
Map<String, dynamic> _parseJson(String text) {
  return jsonDecode(text) as Map<String, dynamic>;
}

/// Comprehensive isolate processing: decodes AND normalizes to keep UI thread idle
Map<String, List<dynamic>> _parseAndNormalize(String text) {
  final decoded = jsonDecode(text) as Map<String, dynamic>;
  return {
    'desain': _normaliseRows(decoded['desain'], const [
      'timestamp',
      'nama',
      'deskripsi',
      'linkgambar',
      'tag',
      'whatsapp',
      'status',
      'keterangan',
      'min_order',
      'harga',
      'pic_id',
      'tipe_order',
      'varian',
      'diskon',
      'shopee_url',
      'wa_url',
    ]),
    'boutique': _normaliseRows(decoded['boutique'], const [
      'judul',
      'kategori',
      'deskripsi',
      'harga',
      'diskon',
      'min_order',
      'estimasi',
      'gambar_url',
      'status',
      'pic_id',
      'tipe_order',
      'varian',
      'shopee_url',
      'wa_url',
    ]),
    'fashion': _normaliseRows(decoded['fashion'], const [
      'judul',
      'kategori',
      'deskripsi',
      'harga',
      'diskon',
      'stok',
      'min_order',
      'estimasi',
      'gambar_url',
      'status',
      'pic_id',
      'tipe_order',
      'varian',
      'shopee_url',
      'wa_url',
    ]),
    'surat': _normaliseRows(decoded['surat'], const [
      'judul',
      'kategori',
      'deskripsi',
      'harga',
      'diskon',
      'estimasi',
      'gambar_url',
      'status',
      'pic_id',
      'tipe_order',
      'varian',
      'shopee_url',
      'wa_url',
    ]),
    'pengaturan': _normaliseRows(decoded['pengaturan'], const [
      'key',
      'label',
      'value',
      'group',
    ]),
    'percetakan': _normaliseRows(decoded['percetakan'], const [
      'timestamp',
      'deskripsi',
      'harga',
      'diskon',
      'ikon',
      'whatsapp',
      'status',
      'keterangan',
      'min_order',
      'pic_id',
      'tipe_order',
      'varian',
      'shopee_url',
      'wa_url',
    ]),
    'biroJasa': _normaliseRows(decoded['biroJasa'], const [
      'timestamp',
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
      'username',
    ]),
    'orders': _normaliseRows(decoded['orders'], const [
      'timestamp',
      'order_id',
      'divisi',
      'pic_id',
      'nama_pemesan',
      'no_wa_pemesan',
      'produk_jasa',
      'varian',
      'qty',
      'total_estimasi',
      'status_order',
      'catatan',
    ]),
  };
}

/// Simple row for kwitansi preview
class _KwitansiRow extends StatelessWidget {
  const _KwitansiRow({required this.label, required this.value, this.isTotal = false});
  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: isTotal ? const Color(0xFF0C9B77) : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: isTotal ? 12 : 11,
                  color: isTotal ? const Color(0xFF0C9B77) : const Color(0xFF172033),
                  fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
