import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/seed_data.dart';
import '../models/hasil_scan.dart';
import '../models/item_transaksi.dart';
import '../models/transaksi.dart';
import '../providers/kategori_provider.dart';
import '../providers/transaksi_provider.dart';
import '../utils/format.dart';
import '../utils/helpers.dart';
import '../utils/rupiah_input_formatter.dart';
import '../widgets/dialogs.dart';
import '../widgets/state_views.dart';

class _ItemForm {
  _ItemForm({this.id, String nama = '', this.kategoriId, int? harga})
      : namaC = TextEditingController(text: nama),
        hargaC = TextEditingController(
          text: harga == null ? '' : RupiahInputFormatter.format(harga),
        ),
        key = UniqueKey();

  final String? id;
  final Key key;
  final TextEditingController namaC;
  final TextEditingController hargaC;
  String? kategoriId;

  bool terhapus = false;

  int get harga => RupiahInputFormatter.parse(hargaC.text) ?? 0;

  void dispose() {
    namaC.dispose();
    hargaC.dispose();
  }
}

class ConfirmationScreen extends StatefulWidget {
  final Transaksi? transaksi;
  final SumberResi sumber;

  /// Hasil pembacaan struk (dari ScanScreen); null untuk input manual/edit.
  final HasilScan? hasilScan;

  const ConfirmationScreen({
    super.key,
    this.transaksi,
    this.sumber = SumberResi.kamera,
    this.hasilScan,
  });

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  static const _maksHarga = 100000000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokoC;
  late final TextEditingController _catatanC;
  late final TextEditingController _tanggalC;
  late final TextEditingController _jamC;
  late DateTime _tanggal;
  late SumberResi _sumber;
  final List<_ItemForm> _items = [];
  String? _asalTanggal; // keterangan asal tanggal; hilang setelah pengguna mengubahnya
  late final String _awal; // isi form saat dibuka, untuk mendeteksi perubahan

  bool get _edit => widget.transaksi != null;
  bool get _hasilScan => !_edit && widget.hasilScan != null;

  @override
  void initState() {
    super.initState();
    final t = widget.transaksi;
    _sumber = t?.sumber ?? widget.sumber;
    _tanggal = t?.tanggal ?? DateTime.now();
    _tokoC = TextEditingController(text: t?.toko ?? '');
    _catatanC = TextEditingController(text: t?.catatan ?? '');
    _tanggalC = TextEditingController(text: Format.tanggalPanjang(_tanggal));
    _jamC = TextEditingController(text: Format.jam(_tanggal));

    if (t != null) {
      for (final i in t.items) {
        _items.add(_ItemForm(
          id: i.id,
          nama: i.nama,
          kategoriId: i.kategoriId,
          harga: i.harga,
        ));
      }
    } else if (widget.hasilScan != null) {
      // Isi form dari hasil pembacaan struk; pengguna tetap bisa mengoreksinya.
      final h = widget.hasilScan!;
      _tokoC.text = h.toko.length > 50 ? h.toko.substring(0, 50) : h.toko;
      if (h.tanggal != null) {
        _tanggal = h.tanggal!;
        _tanggalC.text = Format.tanggalPanjang(_tanggal);
        _jamC.text = Format.jam(_tanggal);
        _asalTanggal = 'Tanggal dibaca dari struk.';
      } else {
        _asalTanggal = 'Tanggal tidak terbaca, memakai waktu sekarang.';
      }
      for (final i in h.items) {
        _items.add(_ItemForm(nama: i.nama, kategoriId: i.kategoriId, harga: i.harga));
      }
      if (_items.isEmpty) _items.add(_ItemForm(kategoriId: SeedData.katLain));
    } else {
      _items.add(_ItemForm(kategoriId: SeedData.katLain));
    }
    _awal = _gambaranForm();
  }

  String _gambaranForm() => [
    _tokoC.text.trim(),
    _catatanC.text.trim(),
    _tanggal.toIso8601String(),
    for (final i in _aktif) '${i.namaC.text.trim()}|${i.kategoriId}|${i.hargaC.text.trim()}',
  ].join('|#|');

  /// Hasil scan selalu perlu konfirmasi (hasilnya hilang jika keluar);
  /// selain itu hanya jika isi form sudah berubah.
  bool get _perluKonfirmasi => _hasilScan || _gambaranForm() != _awal;

  @override
  void dispose() {
    _tokoC.dispose();
    _catatanC.dispose();
    _tanggalC.dispose();
    _jamC.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  /// Keterangan di bawah kolom tanggal: asal tanggal (hasil scan) dan, kalau
  /// bukan bulan ini, bulan tempat resi akan tercatat.
  String? get _keteranganTanggal {
    final sekarang = DateTime.now();
    final bukanBulanIni = _tanggal.year != sekarang.year || _tanggal.month != sekarang.month;
    final catatBulan = bukanBulanIni
        ? 'Akan tercatat di ${Format.bulanTahun(_tanggal)}.'
        : null;
    final bagian = [if (_asalTanggal != null) _asalTanggal!, if (catatBulan != null) catatBulan];
    return bagian.isEmpty ? null : bagian.join(' ');
  }

  /// Item yang belum dihapus.
  List<_ItemForm> get _aktif => _items.where((i) => !i.terhapus).toList();

  int get _total => _aktif.fold(0, (sum, i) => sum + i.harga);

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal.isAfter(sekarang) ? sekarang : _tanggal,
      firstDate: DateTime(2020),
      lastDate: sekarang,
    );
    if (hasil == null) return;
    setState(() {
      _asalTanggal = null;
      _tanggal = DateTime(hasil.year, hasil.month, hasil.day, _tanggal.hour, _tanggal.minute);
      _tanggalC.text = Format.tanggalPanjang(_tanggal);
    });
  }

  Future<void> _pilihJam() async {
    final hasil = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_tanggal),
    );
    if (hasil == null) return;
    setState(() {
      _asalTanggal = null;
      _tanggal = DateTime(_tanggal.year, _tanggal.month, _tanggal.day, hasil.hour, hasil.minute);
      _jamC.text = Format.jam(_tanggal);
    });
  }

  void _tambahItem() {
    setState(() => _items.add(_ItemForm(kategoriId: SeedData.katLain)));
  }

  /// Menandai item sebagai dihapus. Barisnya berubah menjadi "Item dihapus"
  /// dengan tombol Urungkan, jadi tidak bergantung pada SnackBar.
  void _hapusItem(int index) {
    setState(() => _items[index].terhapus = true);
  }

  void _urungkanItem(int index) {
    setState(() => _items[index].terhapus = false);
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<TransaksiProvider>();
    if (provider.isSubmitting) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final id = widget.transaksi?.id ?? IdGenerator.next('trx');
    final data = Transaksi(
      id: id,
      toko: _tokoC.text.trim(),
      tanggal: _tanggal,
      sumber: _sumber,
      catatan: _catatanC.text.trim(),
      imagePath: widget.transaksi?.imagePath ?? widget.hasilScan?.imagePath,
      items: [
        for (final i in _aktif)
          ItemTransaksi(
            id: i.id ?? IdGenerator.next('itm'),
            transaksiId: id,
            nama: i.namaC.text.trim(),
            kategoriId: i.kategoriId!,
            harga: i.harga,
          ),
      ],
    );

    final ok = _edit ? await provider.ubah(data) : await provider.tambah(data);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(content: Text(_edit ? 'Perubahan berhasil disimpan.' : 'Resi berhasil disimpan.')),
      );
      if (mounted) navigator.pop();
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Gagal menyimpan. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // keputusan keluar diambil di _saatKembali, saat tombol ditekan
      onPopInvokedWithResult: _saatKembali,
      child: _bangun(context),
    );
  }

  Future<void> _saatKembali(bool didPop, Object? hasil) async {
    if (didPop) return;
    if (!(_perluKonfirmasi)) {
      Navigator.of(context).pop(); // tidak ada yang perlu dibuang
      return;
    }
    final ya = await konfirmasiBuangPerubahan(context,
      judul: _hasilScan ? 'Keluar tanpa menyimpan?' : 'Buang perubahan?',
      pesan: _hasilScan
          ? 'Hasil scan struk belum disimpan dan akan hilang.'
          : 'Perubahan yang belum disimpan akan hilang.',
    );
    if (ya && mounted) Navigator.of(context).pop();
  }

  Widget _bangun(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final kategori = context.watch<KategoriProvider>();
    final menyimpan = context.watch<TransaksiProvider>().isSubmitting;
    // Di layar pendek (mis. landscape) bar total/simpan ikut tergulir agar
    // area isian tidak terhimpit.
    final pendek = MediaQuery.sizeOf(context).height < 500;

    final judul = _edit
        ? 'Edit Resi'
        : (_sumber == SumberResi.manual ? 'Tambah Resi Manual' : 'Validasi Struk');

    Widget body;
    if (kategori.status == LoadStatus.error) {
      body = ErrorView(
        pesan: kategori.errorMessage ?? 'Gagal memuat kategori.',
        onRetry: kategori.muat,
      );
    } else if (kategori.status != LoadStatus.success) {
      body = const LoadingView(pesan: 'Memuat kategori...');
    } else {
      body = _buildForm(kategori, barDiDalam: pendek, menyimpan: menyimpan);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: cs.primaryContainer,
      ),
      body: body,
      bottomNavigationBar: (kategori.status == LoadStatus.success && !pendek)
          ? _buildBottomBar(cs, menyimpan)
          : null,
    );
  }

  InputDecoration _dekor(String label, {Widget? suffix, EdgeInsets? padding, IconData? prefixIcon, String? prefixText}) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      prefixText: prefixText,
      suffixIcon: suffix,
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: cs.onSurfaceVariant) : null,
      filled: true,
      fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: cs.primary, width: 1.5)),
      contentPadding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  /// Sumber resi ditentukan otomatis dari cara resi dicatat, jadi cukup
  /// ditampilkan sebagai label kecil, bukan kolom isian.
  Widget _chipSumber() {
    final warna = Format.warnaSumber(_sumber);
    return Tooltip(
      message: 'Ditentukan otomatis dari cara resi dicatat',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: warna.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Format.ikonSumber(_sumber), size: 14, color: warna),
            const SizedBox(width: 6),
            Text(
              Format.labelSumber(_sumber),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna),
            ),
          ],
        ),
      ),
    );
  }

  /// Penghitung karakter baru tampil saat sudah dekat batas (90%), supaya
  /// form tidak ramai oleh angka yang jarang dibutuhkan.
  Widget? _penghitung(
      BuildContext context, {
        required int currentLength,
        required bool isFocused,
        required int? maxLength,
      }) {
    if (maxLength == null || currentLength < maxLength * 0.9) return null;
    return Text(
      '$currentLength/$maxLength',
      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }

  Widget _buildForm(KategoriProvider kategori, {bool barDiDalam = false, bool menyimpan = false}) {
    final cs = Theme.of(context).colorScheme;
    final jumlahLain =
    _hasilScan ? _aktif.where((i) => i.kategoriId == SeedData.katLain).length : 0;
    final simulasi = widget.hasilScan?.simulasi == true;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_hasilScan) ...[
            Container(
              height: 160,
              width: double.infinity,
              margin: const EdgeInsets.only(top: 16),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: widget.hasilScan?.gambar != null
                  ? Image.memory(widget.hasilScan!.gambar!, fit: BoxFit.contain)
                  : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image, size: 40, color: cs.onSurfaceVariant),
                    Text('Tidak ada pratinjau', style: TextStyle(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.warning_amber_rounded, size: 20, color: cs.error),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          simulasi ? 'Hasil simulasi, bukan dari struk asli' : 'Periksa dulu sebelum menyimpan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: cs.onErrorContainer,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          simulasi
                              ? 'Isinya hanya contoh. Sesuaikan sebelum menyimpan.'
                              : 'AI bisa salah membaca nama barang, harga, tanggal, atau kategori. '
                              'Cocokkan setiap baris dengan struk aslimu.',
                          style: TextStyle(fontSize: 12, height: 1.35, color: cs.onErrorContainer),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (jumlahLain > 0) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.category_rounded, size: 18, color: cs.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$jumlahLain item masih di "Lain-lain". Pilih kategori yang sesuai bila perlu.',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Informasi Resi',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              _chipSumber(),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _tokoC,
            maxLength: 50,
            buildCounter: _penghitung,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: _dekor('Nama Toko / Sumber'),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isEmpty) return 'Nama toko wajib diisi';
              if (s.length < 2) return 'Nama toko minimal 2 karakter';
              if (s.length > 50) return 'Nama toko maksimal 50 karakter';
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _tanggalC,
                  readOnly: true,
                  onTap: _pilihTanggal,
                  decoration: _dekor('Tanggal', suffix: const Icon(Icons.calendar_today_rounded, size: 18)),
                  validator: (_) => _tanggal.isAfter(DateTime.now())
                      ? 'Tanggal/jam tidak boleh di masa depan'
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _jamC,
                  readOnly: true,
                  onTap: _pilihJam,
                  decoration: _dekor('Jam', suffix: const Icon(Icons.access_time_rounded, size: 18)),
                ),
              ),
            ],
          ),
          if (_keteranganTanggal != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.info_outline_rounded, size: 14, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _keteranganTanggal!,
                      style: TextStyle(fontSize: 12, height: 1.3, color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _catatanC,
            maxLength: 120,
            buildCounter: _penghitung,
            maxLines: 3,
            minLines: 1,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            decoration: _dekor('Catatan (opsional)'),
            validator: (v) => (v?.length ?? 0) > 120 ? 'Catatan maksimal 120 karakter' : null,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rincian Item (${_aktif.length})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: _tambahItem,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah Item'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _items.length; i++) _buildItemCard(i, kategori),
          if (barDiDalam) ...[
            const SizedBox(height: 8),
            _buildBottomBar(cs, menyimpan),
          ],
        ],
      ),
    );
  }

  Widget _buildItemCard(int index, KategoriProvider kategori) {
    final item = _items[index];
    final kategoriValid = kategori.items.any((k) => k.id == item.kategoriId) ? item.kategoriId : null;
    final cs = Theme.of(context).colorScheme;

    if (item.terhapus) {
      return Container(
        key: item.key,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(Icons.delete_outline_rounded, size: 20, color: cs.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Item dihapus', style: TextStyle(color: cs.onSurfaceVariant)),
            ),
            TextButton.icon(
              onPressed: () => _urungkanItem(index),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: const Text('Urungkan'),
            ),
          ],
        ),
      );
    }

    final nomor = _items.take(index).where((i) => !i.terhapus).length + 1;

    return Container(
      key: item.key,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Item $nomor', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer, fontSize: 12)),
              ),
              const Spacer(),
              if (_aktif.length > 1)
                IconButton(
                  tooltip: 'Hapus item',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                  onPressed: () => _hapusItem(index),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: item.namaC,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: _dekor('Nama Barang', prefixIcon: Icons.shopping_bag_outlined),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isEmpty) return 'Nama barang wajib diisi';
              if (s.length > 40) return 'Maksimal 40 karakter';
              return null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: kategoriValid,
            isExpanded: true,
            decoration: _dekor('Kategori', prefixIcon: Icons.category_outlined),
            items: [
              for (final k in kategori.items)
                DropdownMenuItem(value: k.id, child: Text(k.nama, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => item.kategoriId = v),
            validator: (v) => v == null ? 'Pilih kategori' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: item.hargaC,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            textInputAction: TextInputAction.done,
            decoration: _dekor('Harga', prefixIcon: Icons.payments_outlined, prefixText: 'Rp '),
            onChanged: (_) => setState(() {}),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isEmpty) return 'Harga wajib diisi';
              final n = RupiahInputFormatter.parse(s);
              if (n == null || n <= 0) return 'Harus lebih dari 0';
              if (n > _maksHarga) return 'Harga maksimal ${Format.rupiah(_maksHarga)}';
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ColorScheme cs, bool menyimpan) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Pengeluaran', style: TextStyle(fontSize: 12)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Format.rupiah(_total),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: menyimpan ? null : _simpan,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
              icon: menyimpan
                  ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.save),
              label: Text(menyimpan ? 'Menyimpan...' : (_edit ? 'Simpan Perubahan' : 'Simpan Data')),
            ),
          ],
        ),
      ),
    );
  }
}