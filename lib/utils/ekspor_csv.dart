import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../models/kategori.dart';
import '../models/transaksi.dart';

/// Satu baris per item resi.
String bangunCsv(List<Transaksi> data, List<Kategori> kategori) {
  final nama = {for (final k in kategori) k.id: k.nama};
  String q(Object? v) => '"${v.toString().replaceAll('"', '""')}"';
  return [
    'tanggal,toko,sumber,item,kategori,harga,catatan',
    for (final t in data)
      for (final i in t.items)
        [
          t.tanggal.toIso8601String().substring(0, 10),
          t.toko,
          t.sumber.name,
          i.nama,
          nama[i.kategoriId] ?? i.kategoriId,
          i.harga,
          t.catatan,
        ].map(q).join(','),
  ].join('\n');
}

Future<void> bagikanCsv(List<Transaksi> data, List<Kategori> kategori) =>
    SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(utf8.encode('\uFEFF${bangunCsv(data, kategori)}'), mimeType: 'text/csv')],
      fileNameOverrides: ['bonku_resi.csv'],
    ));