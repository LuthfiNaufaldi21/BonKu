import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Salinan data untuk mode offline, tersimpan terenkripsi (Android Keystore).
class SalinanOffline {
  SalinanOffline._();
  static const _brankas = FlutterSecureStorage();

  static String _kunci(String nama) => '${nama}_${FirebaseAuth.instance.currentUser?.uid}';

  static Future<void> simpan(String nama, Object data) =>
      _brankas.write(key: _kunci(nama), value: jsonEncode(data)).catchError((_) {});

  static Future<Object?> baca(String nama) async {
    final s = await _brankas.read(key: _kunci(nama));
    return s == null ? null : jsonDecode(s);
  }

  /// Hapus semua salinan (saat keluar akun atau hapus akun).
  static Future<void> hapusSemua() => _brankas.deleteAll().catchError((_) {});
}

/// True jika galat disebabkan tidak ada koneksi (bukan masalah izin/data).
bool galatJaringan(Object e) =>
    e is TimeoutException || (e is FirebaseException && e.code == 'unavailable');

const pesanOffline =
    'Tidak ada koneksi internet. Periksa jaringanmu, lalu tarik ke bawah atau ketuk "Coba lagi".';

CollectionReference<Map<String, dynamic>> koleksiPengguna(
    String nama, {
      FirebaseFirestore? db,
      FirebaseAuth? auth,
    }) {
  final uid = (auth ?? FirebaseAuth.instance).currentUser?.uid;
  if (uid == null) throw Exception('Belum masuk. Silakan masuk terlebih dulu.');
  return (db ?? FirebaseFirestore.instance).collection('users').doc(uid).collection(nama);
}

Future<T> lindungi<T>(Future<T> Function() aksi, {Duration? batas}) async {
  try {
    final proses = aksi();
    return batas == null ? await proses : await proses.timeout(batas);
  } on TimeoutException {
    throw Exception('Koneksi lambat atau terputus. Perubahan disinkronkan saat kembali online.');
  } on FirebaseException catch (e) {
    throw Exception(_pesan(e.code));
  }
}

String _pesan(String kode) {
  switch (kode) {
    case 'permission-denied':
      return 'Tidak punya izin mengakses data. Coba keluar lalu masuk lagi.';
    case 'unauthenticated':
      return 'Sesi berakhir. Silakan masuk ulang.';
    case 'unavailable':
      return 'Server tidak dapat dijangkau. Periksa koneksi internet.';
    case 'not-found':
      return 'Data tidak ditemukan';
    default:
      return 'Gagal mengakses data ($kode).';
  }
}

Future<void> tulisBatch(
    FirebaseFirestore db,
    List<void Function(WriteBatch batch)> operasi,
    ) async {
  const ukuran = 400;
  for (var i = 0; i < operasi.length; i += ukuran) {
    final batch = db.batch();
    for (final op in operasi.skip(i).take(ukuran)) {
      op(batch);
    }
    await batch.commit();
  }
}

/// Menghapus seluruh data milik pengguna di Firestore (resi, kategori, profil).
Future<void> hapusDataPengguna(String uid, {FirebaseFirestore? db}) async {
  final firestore = db ?? FirebaseFirestore.instance;
  final induk = firestore.collection('users').doc(uid);
  for (final nama in ['transaksi', 'kategori', 'profil']) {
    final snap = await induk.collection(nama).get(const GetOptions(source: Source.server));
    await tulisBatch(firestore, [
      for (final d in snap.docs) (batch) => batch.delete(d.reference),
    ]);
  }
}