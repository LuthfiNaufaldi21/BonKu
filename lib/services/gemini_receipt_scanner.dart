import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../data/seed_data.dart';
import '../models/hasil_scan.dart';
import '../models/kategori.dart';
import '../utils/tebak_kategori.dart';
import 'receipt_scanner.dart';

class GeminiReceiptScanner implements ReceiptScanner {
  GeminiReceiptScanner({List<String>? kandidatModel})
      : _kandidat = kandidatModel ?? kandidatBawaan;

  static const kandidatBawaan = [
    'gemini-3.1-flash-lite',
    'gemini-3.5-flash',
    'gemini-3.8-flash',
    'gemini-3.7-flash',
    'gemini-3.6-flash',
  ];

  static const _maksItem = 100;
  static const _maksHarga = 1000000000; // Rp 1 miliar per item

  final List<String> _kandidat;
  final Map<String, GenerativeModel> _model = {};
  String? _modelBerhasil;

  GenerativeModel _ambilModel(String nama) => _model.putIfAbsent(
    nama,
        () => FirebaseAI.googleAI().generativeModel(
      model: nama,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.1,
        maxOutputTokens: 8192, // model baru "berpikir" dulu; beri ruang cukup
      ),
    ),
  );

  @override
  Future<HasilScan> pindai({
    required Uint8List gambar,
    required String mimeType,
    required List<Kategori> kategori,
  }) async {
    final namaKategori = [for (final k in kategori) k.nama];
    final namaLain = kategori
        .where((k) => k.id == SeedData.katLain)
        .map((k) => k.nama)
        .firstOrNull ??
        'Lain-lain / Belum Dikategorikan';
    final prompt = _susunPrompt(namaKategori, namaLain);

    final urutan = _modelBerhasil != null ? [_modelBerhasil!] : _kandidat;
    final dicoba = <String>[];
    Object? galatTerakhir;

    for (final nama in urutan) {
      dicoba.add(nama);
      try {
        final respons = await _ambilModel(nama)
            .generateContent([
          Content.multi([TextPart(prompt), InlineDataPart(mimeType, gambar)]),
        ])
            .timeout(const Duration(seconds: 40));

        final teks = respons.text;
        if (teks == null || teks.trim().isEmpty) {
          throw ScanException(
            'AI tidak mengembalikan hasil. Coba foto yang lebih jelas.',
            detail: 'Respons kosong dari model $nama.',
          );
        }
        final hasil = _urai(teks, kategori, nama);
        _modelBerhasil = nama;
        if (kDebugMode) debugPrint('Gemini OK dengan model $nama');
        return hasil;
      } on ScanException {
        rethrow;
      } on TimeoutException {
        throw ScanException(
          'Pembacaan terlalu lama. Periksa koneksi lalu coba lagi.',
          detail: 'Timeout pada model $nama.',
        );
      } catch (e) {
        if (kDebugMode) debugPrint('Gemini error ($nama): $e');
        galatTerakhir = e;
        if (_modelBerhasil == nama) _modelBerhasil = null; // model ini tidak lagi bisa dipakai
        if (_bolehCobaModelLain(e) && nama != urutan.last) continue;
        throw _petakan(e, dicoba);
      }
    }
    throw _petakan(galatTerakhir ?? 'Tidak ada model yang dicoba.', dicoba);
  }

  /// Model tidak ada (404) atau kuotanya habis: coba model lain.
  bool _bolehCobaModelLain(Object e) {
    final t = e.toString().toLowerCase();
    return t.contains('404') ||
        t.contains('not found') ||
        t.contains('not_found') ||
        t.contains('no longer available') ||
        t.contains('not supported') ||
        t.contains('429') ||
        t.contains('quota') ||
        t.contains('resource_exhausted') ||
        t.contains('internal') ||
        t.contains('500') ||
        t.contains('503') ||
        t.contains('overloaded');
  }

  String _susunPrompt(List<String> namaKategori, String namaLain) => '''
Kamu adalah pembaca struk belanja dan bukti pembayaran digital (kasir, m-banking, e-wallet) berbahasa Indonesia.
Dari gambar, ekstrak data pengeluaran dan balas HANYA dengan JSON berbentuk:
{"toko": string, "tanggal": "YYYY-MM-DD" atau null, "jam": "HH:mm" atau null, "items": [{"nama": string, "harga": integer, "kategori": string}]}

Aturan data:
- "harga" adalah subtotal item dalam Rupiah, bilangan bulat tanpa titik, koma, atau simbol (contoh: 25000).
- Satu baris per barang atau jasa. Jika hanya ada total tanpa rincian (mis. bukti transfer atau e-wallet), buat satu item yang menggambarkan transaksinya dengan harga sama dengan total.
- Abaikan baris Total, Subtotal keseluruhan, Tunai, Kembalian, dan Pembulatan.
- Abaikan yang bukan pengeluaran: Tarik Tunai, isi saldo e-wallet atau rekening, dan transfer ke rekening sendiri. Pembelian top up game, voucher, atau pulsa ADALAH pengeluaran dan harus dibaca.
- "nama" ditulis jelas dan spesifik, sertakan produk atau tujuannya (contoh: "Top Up Mobile Legends 86 Diamond", bukan "Top Up").
- Biaya admin atau layanan ditulis sebagai item terpisah bernama "Biaya Admin" dengan kategori yang sama dengan transaksi utamanya.
- Jika gambar bukan struk atau tidak terbaca, kembalikan {"toko": "", "tanggal": null, "jam": null, "items": []}.

Aturan kategori:
- "kategori" harus salah satu dari daftar ini, persis sama penulisannya: ${namaKategori.join(', ')}.
- Pilih kategori yang PALING dekat maknanya. Pakai "$namaLain" hanya jika benar-benar tidak ada yang cocok.
- Untuk bukti pembayaran digital (GoPay, OVO, DANA, ShopeePay, m-banking, marketplace), tentukan kategori dari TUJUAN atau PRODUK transaksinya, bukan dari nama aplikasinya.
- Panduan: top up game, voucher game, langganan streaming, tiket bioskop atau konser = hiburan. Makanan, minuman, dan belanja harian = konsumsi. Ojek online, bensin, parkir, tol, tiket kereta atau pesawat = transportasi. Buku, kursus, alat tulis, UKT = edukasi. Obat, vitamin, dokter, apotek = kesehatan. Cocokkan dengan nama kategori yang paling mirip dari daftar di atas.
''';

  HasilScan _urai(String mentah, List<Kategori> kategori, String model) {
    var teks = mentah.trim();
    if (teks.startsWith('```')) {
      teks = teks.replaceAll(RegExp(r'^```(?:json)?\s*|\s*```$'), '').trim();
    }

    Object? data;
    try {
      data = jsonDecode(teks);
    } catch (_) {
      throw ScanException(
        'Hasil AI tidak bisa dibaca. Coba foto ulang.',
        detail: 'JSON tidak valid dari $model. Awal respons: ${_potong(teks, 200)}',
      );
    }
    if (data is! Map<String, dynamic>) {
      throw ScanException(
        'Hasil AI tidak bisa dibaca. Coba foto ulang.',
        detail: 'Bentuk JSON tidak sesuai dari $model: ${_potong(teks, 200)}',
      );
    }

    var toko = (data['toko'] ?? '').toString().trim();
    if (toko.length > 50) toko = toko.substring(0, 50).trimRight();

    final peta = {for (final k in kategori) k.nama.toLowerCase().trim(): k.id};
    final idAda = {for (final k in kategori) k.id};
    String idKategori(Object? nama) =>
        peta[(nama ?? '').toString().toLowerCase().trim()] ?? SeedData.katLain;

    final items = <ItemScan>[];
    for (final r in (data['items'] as List<dynamic>? ?? const [])) {
      if (r is! Map) continue;
      var nama = (r['nama'] ?? '').toString().trim();
      final harga = _keInt(r['harga']);
      if (items.length >= _maksItem) break;
      if (nama.isEmpty || harga == null || harga <= 0 || harga > _maksHarga) continue;
      if (nama.length > 40) nama = nama.substring(0, 40).trimRight();

      var id = idKategori(r['kategori']);
      // Jaring pengaman: kalau AI menjawab Lain-lain, coba tebak dari kata kunci.
      if (id == SeedData.katLain) {
        id = TebakKategori.tebak('$nama $toko', idAda) ?? id;
      }
      items.add(ItemScan(nama: nama, kategoriId: id, harga: harga));
    }

    if (items.isEmpty) {
      throw ScanException(
        'Tidak ada pengeluaran yang terbaca. Pastikan foto jelas dan memuat rincian belanja.',
        detail: 'Daftar item kosong dari $model. Respons: ${_potong(teks, 200)}',
      );
    }

    DateTime? tanggal;
    final tgl = (data['tanggal'] ?? '').toString().trim();
    if (tgl.isNotEmpty) {
      final jam = (data['jam'] ?? '').toString().trim();
      tanggal = DateTime.tryParse(jam.isEmpty ? tgl : '$tgl $jam') ?? DateTime.tryParse(tgl);
    }
    if (tanggal != null && (tanggal.isAfter(DateTime.now()) || tanggal.year < 2020)) {
      tanggal = null; // tidak masuk akal, biarkan form memakai waktu sekarang
    }

    return HasilScan(toko: toko, tanggal: tanggal, items: items);
  }

  int? _keInt(Object? v) {
    if (v is num) return v.round();
    if (v is String) return int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), ''));
    return null;
  }

  String _potong(String s, int maks) => s.length <= maks ? s : '${s.substring(0, maks)}...';

  /// Menerjemahkan galat teknis menjadi pesan yang mudah dipahami.
  ScanException _petakan(Object e, List<String> dicoba) {
    final t = e.toString().toLowerCase();
    final detail = 'Model dicoba: ${dicoba.join(', ')}\n${_potong(e.toString(), 400)}';

    if (t.contains('app check') || t.contains('appcheck') || t.contains('app_check')) {
      return ScanException(
        'Pemindai tidak bisa memverifikasi perangkat ini. Pastikan BonKu dipasang dari sumber resmi, atau catat lewat Input Manual.',
        detail: '$detail\nPetunjuk: daftarkan token debug di Firebase Console (App Check).',
      );
    }
    if (t.contains('404') || t.contains('not found') || t.contains('not_found')) {
      return ScanException(
        'Layanan pembaca struk sedang tidak tersedia. Coba lagi nanti atau gunakan Input Manual.',
        detail: '$detail\nPetunjuk: perbarui daftar model di GeminiReceiptScanner.',
      );
    }
    if (t.contains('429') ||
        t.contains('quota') ||
        t.contains('resource_exhausted') ||
        t.contains('rate limit') ||
        t.contains('too many')) {
      return ScanException(
        'Kuota AI gratis sedang habis. Coba lagi nanti, isi manual, atau pakai pemindai simulasi.',
        kuotaHabis: true,
        detail: detail,
      );
    }
    if (t.contains('not been used') ||
        t.contains('not enabled') ||
        t.contains('service_disabled') ||
        t.contains('api has not')) {
      return ScanException(
        'Layanan pembaca struk belum aktif. Coba lagi nanti atau gunakan Input Manual.',
        detail: '$detail\nPetunjuk: aktifkan Firebase AI Logic di Firebase Console.',
      );
    }
    if (t.contains('permission') || t.contains('403')) {
      return ScanException(
        'Akses ke layanan pembaca struk ditolak. Coba lagi nanti atau gunakan Input Manual.',
        detail: '$detail\nPetunjuk: periksa pengaturan AI Logic dan App Check di Firebase Console.',
      );
    }
    if (t.contains('internal') || t.contains('500') || t.contains('503') || t.contains('overloaded')) {
      return ScanException(
        'Layanan AI sedang gangguan. Coba lagi beberapa saat, isi manual, atau pakai pemindai simulasi.',
        detail: detail,
      );
    }
    if (t.contains('socket') ||
        t.contains('network') ||
        t.contains('unavailable') ||
        t.contains('host lookup') ||
        t.contains('connection')) {
      return ScanException('Tidak ada koneksi internet. Coba lagi.', detail: detail);
    }
    return ScanException('Gagal membaca struk. Coba lagi.', detail: detail);
  }
}