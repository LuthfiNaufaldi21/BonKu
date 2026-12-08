import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/seed_data.dart';
import '../models/transaksi.dart';
import '../providers/auth_provider.dart';
import '../providers/preferensi_provider.dart';
import '../providers/transaksi_provider.dart';
import '../services/pengingat.dart';
import '../services/share_intake.dart';
import '../utils/helpers.dart';
import '../widgets/state_views.dart';
import 'confirmation_screen.dart';
import 'home_screen.dart';
import 'notifikasi_screen.dart';
import 'pengaturan_screen.dart';
import 'profil_screen.dart';
import 'scan_screen.dart';
import 'semua_resi_screen.dart';
import 'statistik_screen.dart';

/// Jumlah resi yang masih punya item di Lain-lain; -1 jika data belum siap.
int _hitungLainLain(TransaksiProvider t) => t.status == LoadStatus.success
    ? t.items.where((x) => x.items.any((i) => i.kategoriId == SeedData.katLain)).length
    : -1;

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  int? _lainTerakhir;
  bool _otomatisDibatalkan = false;

  @override
  void initState() {
    super.initState();
    ShareIntake.instance.tertunda.addListener(_periksaKiriman);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _periksaKiriman();
      if (mounted && context.read<AuthProvider>().sudahMasuk) Pengingat.jadwalkanWrapped();
    });
  }

  @override
  void dispose() {
    ShareIntake.instance.tertunda.removeListener(_periksaKiriman);
    super.dispose();
  }

  /// Notifikasi otomatis: pengingat Lain-lain mengikuti jumlah resi terbaru,
  /// dan semuanya dibatalkan saat pengguna keluar akun atau akunnya dihapus.
  void _aturPengingatOtomatis(bool masuk, int lain) {
    if (!masuk) {
      if (!_otomatisDibatalkan) {
        _otomatisDibatalkan = true;
        _lainTerakhir = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => Pengingat.batalkanOtomatis());
      }
      return;
    }
    _otomatisDibatalkan = false;
    if (lain < 0 || lain == _lainTerakhir) return;
    _lainTerakhir = lain;
    WidgetsBinding.instance.addPostFrameCallback((_) => Pengingat.aturLainLain(lain));
  }

  void _periksaKiriman() {
    final kiriman = ShareIntake.instance.tertunda.value;
    if (kiriman == null || !mounted) return;
    ShareIntake.instance.tertunda.value = null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScanScreen(sumber: SumberResi.share, gambarAwal: kiriman),
      ),
    );
  }

  void _changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  late final List<Widget> _pages = [
    HomeScreen(onViewAllPressed: () => _changeTab(2), onTambahPressed: _pilihSumber),
    const StatistikScreen(),
    SemuaResiScreen(onTambahPressed: _pilihSumber),
    const ProfilScreen(),
  ];

  void _bukaForm(SumberResi sumber) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => sumber == SumberResi.manual
            ? const ConfirmationScreen(sumber: SumberResi.manual)
            : ScanScreen(sumber: sumber),
      ),
    );
  }

  void _pilihSumber() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Text(
                    'Pilih Sumber Struk',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.qr_code_scanner_rounded, color: Colors.teal),
                  title: const Text('Scan Struk Fisik'),
                  subtitle: const Text('Foto struk dengan kamera perangkat'),
                  onTap: () => _bukaForm(SumberResi.kamera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: Colors.teal),
                  title: const Text('Pilih dari Galeri'),
                  subtitle: const Text('Impor tangkapan layar'),
                  onTap: () => _bukaForm(SumberResi.share),
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note_rounded, color: Colors.teal),
                  title: const Text('Input Manual'),
                  subtitle: const Text('Isi data pengeluaran tanpa scan'),
                  onTap: () => _bukaForm(SumberResi.manual),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pref = context.watch<PreferensiProvider>();
    final offline = context.select<TransaksiProvider, bool>((t) => t.offline);
    final masuk = context.select<AuthProvider, bool>((a) => a.sudahMasuk);
    final lain = context.select<TransaksiProvider, int>(_hitungLainLain);
    final pendek = MediaQuery.sizeOf(context).height < 500;

    _aturPengingatOtomatis(masuk, lain);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        toolbarHeight: pendek ? 56 : 75,
        title: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: colorScheme.primaryContainer,
              backgroundImage: pref.fotoBytes != null ? MemoryImage(pref.fotoBytes!) : null,
              child: pref.fotoBytes == null
                  ? Icon(Icons.person_outline_rounded, color: colorScheme.primary)
                  : null,
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Halo, ${pref.namaTampil.split(' ').first} 👋',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Siap memindai struk?',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PengaturanScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Notifikasi',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (offline)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: BannerOffline(),
            ),
          Expanded(child: IndexedStack(index: _currentIndex, children: _pages)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: pendek ? 56 : 70,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _buildNavItem(Icons.home_rounded, 'Beranda', 0, theme)),
              Expanded(child: _buildNavItem(Icons.pie_chart_rounded, 'Statistik', 1, theme)),
              Expanded(
                child: Center(
                  child: Tooltip(
                    message: 'Tambah resi',
                    child: InkWell(
                      onTap: _pilihSumber,
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        height: pendek ? 44 : 56,
                        width: pendek ? 44 : 56,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          color: colorScheme.onPrimary,
                          size: pendek ? 28 : 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildNavItem(Icons.receipt_long_rounded, 'Semua Resi', 2, theme)),
              Expanded(child: _buildNavItem(Icons.person_rounded, 'Profil', 3, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index, ThemeData theme) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: () => _changeTab(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}