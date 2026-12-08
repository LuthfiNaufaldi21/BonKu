import 'package:bonku_app/data/seed_data.dart';
import 'package:bonku_app/utils/tebak_kategori.dart';
import 'package:bonku_app/utils/wrapped_jadwal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WrappedJadwal', () {
    test('tidak tersedia di tengah bulan', () {
      expect(WrappedJadwal.bulanTersedia(DateTime(2026, 12, 15)), isNull);
      expect(WrappedJadwal.bulanTersedia(DateTime(2026, 12, 6)), isNull);
    });
    test('belum tersedia sebelum 19.00 di hari terakhir', () {
      expect(WrappedJadwal.bulanTersedia(DateTime(2026, 12, 31, 18, 59)), isNull);
    });
    test('tersedia mulai hari terakhir 19.00', () {
      expect(WrappedJadwal.bulanTersedia(DateTime(2026, 12, 31, 19)), DateTime(2026, 12));
    });
    test('tetap tersedia sampai tanggal 5 bulan berikutnya, lintas tahun', () {
      expect(WrappedJadwal.bulanTersedia(DateTime(2027, 1, 1)), DateTime(2026, 12));
      expect(WrappedJadwal.bulanTersedia(DateTime(2027, 1, 5, 23, 59)), DateTime(2026, 12));
      expect(WrappedJadwal.bulanTersedia(DateTime(2027, 1, 6)), isNull);
    });
    test('hari terakhir mengikuti panjang bulan (Februari)', () {
      expect(WrappedJadwal.waktuBuka(DateTime(2027, 2)), DateTime(2027, 2, 28, 19));
      expect(WrappedJadwal.waktuBuka(DateTime(2028, 2)), DateTime(2028, 2, 29, 19));
    });
  });

  group('TebakKategori', () {
    final semua = {
      SeedData.katKonsumsi,
      SeedData.katTransportasi,
      SeedData.katEdukasi,
      SeedData.katKesehatan,
      SeedData.katHiburan,
    };

    test('top up game -> Hiburan', () {
      expect(
        TebakKategori.tebak('Top Up Mobile Legends 86 Diamond GoPay', semua),
        SeedData.katHiburan,
      );
    });
    test('makanan online -> Konsumsi', () {
      expect(TebakKategori.tebak('GoFood Ayam Geprek', semua), SeedData.katKonsumsi);
    });
    test('parkir -> Transportasi', () {
      expect(TebakKategori.tebak('Parkir Mall', semua), SeedData.katTransportasi);
    });
    test('kata utuh saja, bukan potongan kata', () {
      expect(TebakKategori.tebak('Tolak Angin', semua), isNull);
    });
    test('tidak tahu -> null', () {
      expect(TebakKategori.tebak('Biaya Admin', semua), isNull);
    });
    test('kategori yang tidak dimiliki pengguna tidak dipakai', () {
      expect(TebakKategori.tebak('Netflix', {SeedData.katKonsumsi}), isNull);
    });
  });
}