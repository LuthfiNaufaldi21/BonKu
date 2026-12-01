class Pengguna {
  final String uid;
  final String email;
  final String nama;
  final DateTime? dibuatPada;

  const Pengguna({
    required this.uid,
    required this.email,
    this.nama = '',
    this.dibuatPada,
  });
}