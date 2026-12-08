import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaksi.dart';
import '../providers/kategori_provider.dart';
import '../providers/transaksi_provider.dart';
import '../utils/format.dart';
import '../utils/helpers.dart';
import '../widgets/state_views.dart';
import '../widgets/transaksi_card.dart';
import 'resi_detail_screen.dart';

class SemuaResiScreen extends StatefulWidget {
  /// Membuka pilihan sumber resi; dipakai tombol di empty state.
  final VoidCallback? onTambahPressed;

  const SemuaResiScreen({super.key, this.onTambahPressed});

  @override
  State<SemuaResiScreen> createState() => _SemuaResiScreenState();
}

class _SemuaResiScreenState extends State<SemuaResiScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  SumberResi? _sumber; // null = semua sumber
  String? _kategoriId; // null = semua kategori

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Galeri dan Share dijadikan satu pilihan.
  static String _labelSumber(SumberResi s) =>
      s == SumberResi.share ? 'Galeri/Share' : Format.labelSumber(s);

  bool get _adaFilter => _sumber != null || _kategoriId != null || _query.trim().isNotEmpty;

  /// Jumlah resi per kategori di antara resi bersumber [sumber] (null = semua).
  Map<String, int> _hitungKategori(List<Transaksi> data, SumberResi? sumber) {
    final hasil = <String, int>{};
    for (final t in data) {
      if (sumber != null && t.sumber != sumber) continue;
      for (final id in t.items.map((i) => i.kategoriId).toSet()) {
        hasil[id] = (hasil[id] ?? 0) + 1;
      }
    }
    return hasil;
  }

  /// Filter gabungan: sumber + kategori + kata kunci (toko, nama item, atau nominal).
  List<Transaksi> _filter(List<Transaksi> data) {
    final q = _query.trim().toLowerCase();
    final angka = q.replaceAll(RegExp(r'[^0-9]'), '');
    return data.where((t) {
      if (_sumber != null && t.sumber != _sumber) return false;
      if (_kategoriId != null && !t.items.any((i) => i.kategoriId == _kategoriId)) return false;
      if (q.isEmpty) return true;
      return t.toko.toLowerCase().contains(q) ||
          t.items.any((i) => i.nama.toLowerCase().contains(q)) ||
          (angka.isNotEmpty && t.total.toString().contains(angka));
    }).toList();
  }

  void _pilihSumber(SumberResi? s, List<Transaksi> semua) {
    setState(() {
      _sumber = s;
      // Kategori dipertahankan hanya jika masih ada di sumber yang baru.
      if (_kategoriId != null && !_hitungKategori(semua, s).containsKey(_kategoriId)) {
        _kategoriId = null;
      }
    });
  }

  void _resetFilter() {
    _searchController.clear();
    setState(() {
      _query = '';
      _sumber = null;
      _kategoriId = null;
    });
  }

  void _bukaDetail(String id) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResiDetailScreen(transaksiId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final trx = context.watch<TransaksiProvider>();
    final kategori = context.watch<KategoriProvider>();

    // Seluruh halaman (judul, pencarian, filter, daftar) satu area gulir,
    // sehingga tidak overflow di layar pendek / landscape.
    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              context.read<TransaksiProvider>().muat(),
              context.read<KategoriProvider>().muat(),
            ]);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Semua Resi & Transaksi',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Semua resi yang sudah kamu catat, dari scan maupun input manual',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      _buildSearchBar(theme),
                      if (trx.items.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildFilter(theme, trx.items, kategori),
                      ],
                    ],
                  ),
                ),
              ),
              ..._buildIsi(trx, theme),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildIsi(TransaksiProvider trx, ThemeData theme) {
    Widget isi(Widget child) => SliverFillRemaining(hasScrollBody: false, child: child);

    // Saat tarik-untuk-memuat-ulang, daftar lama tetap tampil.
    final status = (trx.status == LoadStatus.loading && trx.items.isNotEmpty)
        ? LoadStatus.success
        : trx.status;

    switch (status) {
      case LoadStatus.initial:
      case LoadStatus.loading:
        return [isi(const LoadingView(pesan: 'Memuat resi...'))];
      case LoadStatus.error:
        return [
          isi(ErrorView(
            pesan: trx.errorMessage ?? 'Terjadi kesalahan.',
            onRetry: trx.muat,
            tarikUntukMuat: false,
          )),
        ];
      case LoadStatus.success:
        if (trx.isEmpty) {
          return [
            isi(EmptyView(
              icon: Icons.receipt_long_rounded,
              judul: 'Belum ada resi',
              pesan: 'Catat pengeluaranmu dengan scan struk atau isi manual.',
              labelAksi: widget.onTambahPressed == null ? null : 'Catat Resi',
              onAksi: widget.onTambahPressed,
            )),
          ];
        }
        final hasil = _filter(trx.items);
        if (hasil.isEmpty) {
          return [
            isi(EmptyView(
              icon: Icons.search_off_rounded,
              judul: 'Resi tidak ditemukan',
              pesan: 'Coba kata kunci lain atau hapus filter yang aktif.',
              labelAksi: 'Reset filter',
              onAksi: _resetFilter,
            )),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Menampilkan ${hasil.length} dari ${trx.items.length} resi',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.builder(
              itemCount: hasil.length,
              itemBuilder: (context, index) {
                final t = hasil[index];
                return TransaksiCard(transaksi: t, onTap: () => _bukaDetail(t.id));
              },
            ),
          ),
        ];
    }
  }

  Widget _buildSearchBar(ThemeData theme) {
    final cs = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: _searchController,
        style: TextStyle(color: cs.onSurface, fontSize: 14),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari toko, nama barang, atau nominal...',
          hintStyle: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
          border: InputBorder.none,
          icon: Icon(Icons.search_rounded, color: cs.onSurfaceVariant, size: 22),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            tooltip: 'Hapus pencarian',
            onPressed: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
        ),
        onChanged: (value) => setState(() => _query = value),
      ),
    );
  }

  /// Dua baris: pilih Sumber dulu, lalu Kategori (hanya yang ada di sumber itu).
  Widget _buildFilter(ThemeData theme, List<Transaksi> semua, KategoriProvider kategori) {
    final cs = theme.colorScheme;

    Widget baris(String label, List<Widget> chip, {Widget? aksi}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 32,
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              ?aksi,
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: chip),
        ),
      ],
    );

    Widget chipSumber(String label, SumberResi? nilai) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _sumber == nilai,
        onSelected: (_) => _pilihSumber(nilai, semua),
      ),
    );

    final hitung = _hitungKategori(semua, _sumber);
    final jumlahResi = _sumber == null ? semua.length : semua.where((t) => t.sumber == _sumber).length;

    Widget chipKategori(String? id, String label, int jumlah, {Color? warna}) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: id == null ? null : Icon(Format.ikonKategori(id), size: 16, color: warna),
        label: Text('$label · $jumlah'),
        showCheckmark: false,
        selected: _kategoriId == id,
        onSelected: (_) => setState(() => _kategoriId = id),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        baris(
          'Sumber',
          [
            chipSumber('Semua', null),
            for (final s in SumberResi.values) chipSumber(_labelSumber(s), s),
          ],
          aksi: _adaFilter
              ? TextButton.icon(
            onPressed: _resetFilter,
            icon: const Icon(Icons.restart_alt_rounded, size: 16),
            label: const Text('Reset', style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          )
              : null,
        ),
        if (hitung.isNotEmpty)
          baris(
            'Kategori',
            [
              chipKategori(null, 'Semua', jumlahResi),
              for (final k in kategori.items)
                if (hitung.containsKey(k.id))
                  chipKategori(k.id, k.nama, hitung[k.id]!, warna: Color(k.warna)),
            ],
          ),
      ],
    );
  }
}