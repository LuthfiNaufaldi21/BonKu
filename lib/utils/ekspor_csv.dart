import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../models/kategori.dart';
import '../models/transaksi.dart';
import 'format.dart';

/// "Pengeluaranmu Bulan Oktober 2026.csv" atau "Daftar Pengeluaranmu.csv".
String namaFileCsv({DateTime? bulan}) => bulan == null
    ? 'Daftar Pengeluaranmu.csv'
    : 'Pengeluaranmu Bulan ${Format.bulanTahun(bulan)}.csv';

/// Satu baris per item resi.
String bangunCsv(List<Transaksi> data, List<Kategori> kategori) {
  final nama = {for (final k in kategori) k.id: k.nama};
  // Netralkan "CSV injection": sel berawalan = + - @ dianggap rumus oleh Excel/Sheets.
  String q(Object? v) {
    var s = v.toString();
    if (RegExp(r'^[=+\-@\t\r]').hasMatch(s)) s = "'$s";
    return '"${s.replaceAll('"', '""')}"';
  }
  return [
    'Tanggal,Toko,Sumber,Item,Kategori,Harga (Rp),Catatan',
    for (final t in data)
      for (final i in t.items)
        [
          t.tanggal.toIso8601String().substring(0, 10),
          q(t.toko),
          q(Format.labelSumber(t.sumber)),
          q(i.nama),
          q(nama[i.kategoriId] ?? i.kategoriId),
          i.harga,
          q(t.catatan),
        ].join(','),
  ].join('\n');
}

Future<void> bagikanCsv(List<Transaksi> data, List<Kategori> kategori, {DateTime? bulan}) {
  final nama = namaFileCsv(bulan: bulan);
  return SharePlus.instance.share(ShareParams(
    subject: nama.replaceAll('.csv', ''),
    text: 'Laporan pengeluaran dari BonKu.',
    files: [XFile.fromData(utf8.encode('\uFEFF${bangunCsv(data, kategori)}'), mimeType: 'text/csv')],
    fileNameOverrides: [nama],
  ));
}