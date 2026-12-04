import 'package:firebase_auth/firebase_auth.dart';

import '../models/pengguna.dart';
import 'auth_repository.dart';
import 'firestore_util.dart';

/// Autentikasi email dan kata sandi memakai Firebase Authentication.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Pengguna? _petakan(User? u) => u == null
      ? null
      : Pengguna(
    uid: u.uid,
    email: u.email ?? '',
    nama: u.displayName ?? '',
    dibuatPada: u.metadata.creationTime,
  );

  /// Kebijakan kata sandi: minimal 8 karakter, memuat huruf dan angka.
  static String? _cekSandi(String s) {
    if (s.length < 8) return 'Kata sandi minimal 8 karakter.';
    if (!RegExp(r'[A-Za-z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) {
      return 'Kata sandi harus memuat huruf dan angka.';
    }
    return null;
  }

  @override
  Pengguna? get penggunaSaatIni => _petakan(_auth.currentUser);

  @override
  Stream<Pengguna?> get perubahanPengguna => _auth.userChanges().map(_petakan);

  @override
  Future<Pengguna> masuk({required String email, required String sandi}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: sandi,
      );
      return _petakan(cred.user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_pesan(e.code));
    }
  }

  @override
  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String sandi,
  }) async {
    final galat = _cekSandi(sandi);
    if (galat != null) throw AuthException(galat);
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: sandi,
      );
      await cred.user!.updateDisplayName(nama.trim());
      await cred.user!.reload();
      return _petakan(_auth.currentUser)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_pesan(e.code));
    }
  }

  @override
  Future<void> ubahNama(String nama) async {
    final u = _auth.currentUser;
    if (u == null) throw const AuthException('Sesi berakhir. Silakan masuk ulang.');
    try {
      await u.updateDisplayName(nama.trim());
      await u.reload();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_pesan(e.code));
    }
  }

  @override
  Future<void> keluar() async {
    await SalinanOffline.hapusSemua(); // bersihkan salinan data di perangkat
    await _auth.signOut();
  }

  @override
  Future<void> kirimResetSandi(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Jangan membocorkan apakah sebuah email terdaftar.
      if (e.code == 'user-not-found') return;
      throw AuthException(_pesan(e.code));
    }
  }

  @override
  Future<void> hapusAkun({required String sandi}) async {
    final u = _auth.currentUser;
    final email = u?.email;
    if (u == null || email == null) {
      throw const AuthException('Sesi berakhir. Silakan masuk ulang.');
    }
    try {
      await u.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: sandi),
      );
      await hapusDataPengguna(u.uid); // data dulu, selagi masih terautentikasi
      await u.delete();
      await SalinanOffline.hapusSemua();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AuthException('Kata sandi salah.');
      }
      throw AuthException(_pesan(e.code));
    } on FirebaseException catch (e) {
      throw AuthException('Gagal menghapus data (${e.code}). Coba lagi.');
    }
  }

  /// Menerjemahkan kode galat Firebase menjadi pesan yang mudah dipahami.
  String _pesan(String kode) {
    switch (kode) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
      case 'password-does-not-meet-requirements':
        return 'Kata sandi terlalu lemah (minimal 8 karakter, memuat huruf dan angka).';
      case 'requires-recent-login':
        return 'Demi keamanan, masuk ulang terlebih dulu lalu coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'operation-not-allowed':
        return 'Masuk dengan email belum diaktifkan di Firebase Console.';
      default:
        return 'Terjadi kesalahan ($kode). Coba lagi.';
    }
  }
}