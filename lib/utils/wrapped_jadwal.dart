import 'package:flutter/foundation.dart';

import '../models/transaksi.dart';
import 'ringkasan.dart';

class WrappedJadwal {
  WrappedJadwal._();

  static const jamBuka = 19;
  static const hariTutup = 5;

  /// Hanya untuk Mode Demo: paksa banner Wrapped tampil di Beranda.
  static final ValueNotifier<bool> paksaTampil = ValueNotifier(false);

  static int hariTerakhir(DateTime bulan) => DateTime(bulan.year, bulan.month + 1, 0).day;

  /// Saat Wrapped untuk [bulan] dibuka.
  static DateTime waktuBuka(DateTime bulan) =>
      DateTime(bulan.year, bulan.month, hariTerakhir(bulan), jamBuka);

  /// Bulan yang Wrapped-nya sedang tersedia pada [sekarang], atau null.
  static DateTime? bulanTersedia(DateTime sekarang) {
    final bulanIni = DateTime(sekarang.year, sekarang.month);
    if (!sekarang.isBefore(waktuBuka(bulanIni))) return bulanIni;
    if (sekarang.day <= hariTutup) return DateTime(sekarang.year, sekarang.month - 1);
    return null;
  }

  /// Bulan yang tersedia dan punya data transaksi, atau null.
  static DateTime? bulanSiap(List<Transaksi> data, DateTime sekarang) {
    final bulan = bulanTersedia(sekarang);
    if (bulan == null) return null;
    return Ringkasan.pada(data, bulan).isEmpty ? null : bulan;
  }

  /// Bulan yang ditampilkan di Beranda: sesuai jadwal, atau bulan terbaru
  /// jika simulasi Mode Demo menyala.
  static DateTime? bulanTampil(List<Transaksi> data, DateTime sekarang) =>
      paksaTampil.value ? Ringkasan.bulanTerbaru(data) : bulanSiap(data, sekarang);
}