import 'package:bonku_app/data/seed_data.dart';
import 'package:bonku_app/models/item_transaksi.dart';
import 'package:bonku_app/models/kategori.dart';
import 'package:bonku_app/models/transaksi.dart';
import 'package:bonku_app/providers/transaksi_provider.dart';
import 'package:bonku_app/repositories/in_memory_transaksi_repository.dart';
import 'package:bonku_app/utils/ekspor_csv.dart';
import 'package:bonku_app/utils/format.dart';
import 'package:bonku_app/utils/helpers.dart';
import 'package:bonku_app/utils/ringkasan.dart';
import 'package:flutter_test/flutter_test.dart';

Transaksi _t(String id, DateTime tgl, List<int> harga,
    {String kat = SeedData.katKonsumsi, String catatan = ''}) =>
    Transaksi(
      id: id,
      toko: 'Toko $id',
      tanggal: tgl,
      sumber: SumberResi.manual,
      catatan: catatan,
      items: [
        for (var i = 0; i < harga.length; i++)
          ItemTransaksi(id: '$id-$i', transaksiId: id, nama: 'Item $i', kategoriId: kat, harga: harga[i]),
      ],
    );

TransaksiProvider _provider(List<Transaksi> seed) =>
    TransaksiProvider(InMemoryTransaksiRepository(seed: seed, jeda: Duration.zero));

void main() {
  final a = _t('a', DateTime(2026, 1, 5), [1000, 2500]);
  final b = _t('b', DateTime(2026, 2, 9), [4000], kat: SeedData.katHiburan);

  group('Model & util', () {
    test('total transaksi = jumlah harga item', () => expect(a.total, 3500));
    test('Format.rupiah', () {
      expect(Format.rupiah(1250000), 'Rp 1.250.000');
      expect(Format.rupiah(-5000), '-Rp 5.000');
    });
    test('Ringkasan.pada & total', () {
      expect(Ringkasan.pada([a, b], DateTime(2026, 2)).map((e) => e.id), ['b']);
      expect(Ringkasan.total([a, b]), 7500);
    });
    test('Ringkasan.totalPerKategori terurut menurun', () {
      final r = Ringkasan.totalPerKategori([a, b]);
      expect(r.first.key, SeedData.katHiburan);
      expect(r.first.value, 4000);
    });
    test('Ringkasan.bulanTerbaru & daftarBulan', () {
      expect(Ringkasan.bulanTerbaru([]), isNull);
      expect(Ringkasan.bulanTerbaru([a, b]), DateTime(2026, 2));
      expect(Ringkasan.daftarBulan([b, a]), [DateTime(2026, 1), DateTime(2026, 2)]);
    });
    test('bangunCsv: header, baris per item, escape kutip, nama kategori', () {
      final csv = bangunCsv(
        [_t('c', DateTime(2026, 3, 1), [100, 200], catatan: 'a "b"')],
        const [Kategori(id: SeedData.katKonsumsi, nama: 'Konsumsi', warna: 0)],
      ).split('\n');
      expect(csv.length, 3);
      expect(csv.first, 'Tanggal,Toko,Sumber,Item,Kategori,Harga (Rp),Catatan');
      expect(csv[1], '2026-03-01,"Toko c","Manual","Item 0","Konsumsi",100,"a ""b"""');
    });
    test('bangunCsv: sel berawalan rumus dinetralkan (CSV injection)', () {
      final t = _t('z', DateTime(2026, 3, 1), [5], catatan: '@cmd').copyWith(toko: '=1+1');
      final baris = bangunCsv([t], const []).split('\n')[1];
      expect(baris, contains('"\'=1+1"'));
      expect(baris, contains('"\'@cmd"'));
    });
    test('namaFileCsv: semua dan per bulan', () {
      expect(namaFileCsv(), 'Daftar Pengeluaranmu.csv');
      expect(namaFileCsv(bulan: DateTime(2026, 10)), 'Pengeluaranmu Bulan Oktober 2026.csv');
    });
  });

  group('TransaksiProvider', () {
    test('muat: sukses dan terurut terbaru dulu', () async {
      final p = _provider([a, b]);
      await p.muat();
      expect(p.status, LoadStatus.success);
      expect(p.offline, isFalse);
      expect(p.items.map((e) => e.id), ['b', 'a']);
    });
    test('tambah, ubah, hapus', () async {
      final p = _provider([a]);
      await p.muat();
      expect(await p.tambah(b), isTrue);
      expect(p.items.length, 2);
      expect(await p.ubah(b.copyWith(toko: 'Baru')), isTrue);
      expect(p.byId('b')!.toko, 'Baru');
      expect(await p.hapus('a'), isTrue);
      expect(p.byId('a'), isNull);
    });
    test('hapus id tak ada -> gagal dengan pesan', () async {
      final p = _provider([a]);
      await p.muat();
      expect(await p.hapus('zzz'), isFalse);
      expect(p.errorMessage, 'Data tidak ditemukan');
    });
    test('kosongkan lalu pulihkan', () async {
      final p = _provider([a, b]);
      await p.muat();
      await p.kosongkan();
      expect(p.isEmpty, isTrue);
      await p.pulihkan();
      expect(p.items.length, 2);
    });
    test('simulasiGagal membuat operasi gagal', () async {
      final p = _provider([a]);
      await p.muat();
      p.simulasiGagal = true;
      expect(await p.tambah(b), isFalse);
      expect(p.errorMessage, contains('Simulasi gagal'));
      expect(p.items.length, 1);
    });
  });
}