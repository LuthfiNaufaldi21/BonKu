import '../data/seed_data.dart';

class TebakKategori {
  TebakKategori._();

  static RegExp _re(List<String> kata) => RegExp(
    '\\b(?:${kata.map(RegExp.escape).join('|')})\\b',
    caseSensitive: false,
  );

  // Urutan penting: yang pertama cocok menang.
  static final List<(String, RegExp)> _aturan = [
    (
    SeedData.katKonsumsi,
    _re([
      'gofood', 'go food', 'grabfood', 'grab food', 'shopeefood', 'shopee food',
      'makan', 'minum', 'kopi', 'resto', 'restoran', 'cafe', 'kafe', 'bakso',
      'nasi', 'ayam', 'mie', 'roti', 'snack', 'jajan', 'kantin', 'warung', 'boba', 'sembako',
    ]),
    ),
    (
    SeedData.katTransportasi,
    _re([
      'gojek', 'gocar', 'goride', 'grab', 'grabcar', 'grabbike', 'maxim', 'indrive',
      'ojek', 'ojol', 'bensin', 'pertamax', 'pertalite', 'pertamina', 'parkir',
      'tol', 'e-toll', 'etoll', 'krl', 'kereta', 'mrt', 'lrt', 'transjakarta',
      'busway', 'tiket pesawat', 'tiket kereta', 'taksi', 'taxi', 'bluebird',
    ]),
    ),
    (
    SeedData.katEdukasi,
    _re([
      'buku', 'kursus', 'ukt', 'spp', 'pelatihan', 'webinar', 'udemy', 'coursera',
      'alat tulis', 'atk', 'fotokopi', 'fotocopy', 'gramedia', 'seminar', 'bimbel',
    ]),
    ),
    (
    SeedData.katKesehatan,
    _re([
      'apotek', 'obat', 'vitamin', 'dokter', 'klinik', 'rumah sakit', 'bpjs',
      'masker', 'suplemen', 'laboratorium', 'k-24', 'kimia farma', 'halodoc',
    ]),
    ),
    (
    SeedData.katHiburan,
    _re([
      'game', 'voucher game', 'mobile legends', 'mlbb', 'free fire', 'pubg', 'genshin',
      'valorant', 'roblox', 'steam', 'garena', 'diamond', 'playstation', 'psn',
      'nintendo', 'netflix', 'spotify', 'youtube premium', 'disney', 'vidio',
      'bioskop', 'cinema', 'xxi', 'cgv', 'konser', 'karaoke', 'google play', 'app store',
    ]),
    ),
  ];

  /// [idTersedia]: id kategori yang dimiliki pengguna.
  static String? tebak(String teks, Set<String> idTersedia) {
    for (final (id, pola) in _aturan) {
      if (idTersedia.contains(id) && pola.hasMatch(teks)) return id;
    }
    return null;
  }
}