import '../models/transaksi.dart';

abstract class TransaksiRepository {
  Future<List<Transaksi>> getAll();

  bool get dariSalinan;

  Future<Transaksi?> getById(String id);

  Future<void> tambah(Transaksi t);

  Future<void> ubah(Transaksi t);

  Future<void> hapus(String id);

  Future<void> kosongkan();

  Future<void> pulihkan();
}