import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pengguna.dart';
import '../repositories/firestore_profil_repository.dart';
import '../repositories/profil_repository.dart';
import '../services/pengingat.dart';

enum FrekuensiPengingat { harian, bulanan }

class PreferensiProvider extends ChangeNotifier {
  PreferensiProvider({ProfilRepository? profilRepo}) : _profilRepo = profilRepo {
    _muatModeDemo();
  }

  ProfilRepository? _profilRepo;

  ProfilRepository get _repo => _profilRepo ??= FirestoreProfilRepository();

  static const _kModeDemo = 'mode_demo';

  bool _modeDemo = false;
  bool get modeDemo => _modeDemo;

  Future<void> _muatModeDemo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _modeDemo = prefs.getBool(_kModeDemo) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setModeDemo(bool aktif) async {
    if (aktif == _modeDemo) return;
    _modeDemo = aktif;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kModeDemo, aktif);
    } catch (_) {}
  }

  String? _uid;
  String _nama = '';
  String _email = '';
  String _telepon = '';
  String _bio = '';
  Uint8List? _fotoBytes;

  bool _pengingatAktif = true;
  FrekuensiPengingat _frekuensi = FrekuensiPengingat.harian;
  TimeOfDay _jam = const TimeOfDay(hour: 20, minute: 0);

  final Set<String> _notifDibaca = {};
  static const _batasNotifDibaca = 200;

  String get nama => _nama;
  String get email => _email;
  String get telepon => _telepon;
  String get bio => _bio;
  Uint8List? get fotoBytes => _fotoBytes;

  String get namaTampil {
    final n = _nama.trim();
    if (n.isNotEmpty) return n;
    final dariEmail = _email.split('@').first.trim();
    return dariEmail.isEmpty ? 'Pengguna' : dariEmail;
  }

  bool get pengingatAktif => _pengingatAktif;
  FrekuensiPengingat get frekuensi => _frekuensi;
  TimeOfDay get jam => _jam;

  bool sudahDibaca(String idNotif) => _notifDibaca.contains(idNotif);

  void tandaiDibaca(Iterable<String> idNotif) {
    final sebelum = _notifDibaca.length;
    _notifDibaca.addAll(idNotif);
    if (_notifDibaca.length == sebelum) return;
    while (_notifDibaca.length > _batasNotifDibaca) {
      _notifDibaca.remove(_notifDibaca.first);
    }
    notifyListeners();
    _simpanLokal((sp, uid) => sp.setStringList(_k(uid, 'notif_dibaca'), _notifDibaca.toList()));
  }

  String get jamTeks =>
      '${_jam.hour.toString().padLeft(2, '0')}:${_jam.minute.toString().padLeft(2, '0')}';

  String get jadwalTeks => _frekuensi == FrekuensiPengingat.harian
      ? 'Setiap hari pukul $jamTeks'
      : 'Setiap akhir bulan pukul $jamTeks';

  void sinkronkanPengguna(Pengguna? p) {
    final uid = p?.uid;
    if (uid == _uid) {
      if (p == null) return;
      final namaBaru = p.nama.trim();
      if ((namaBaru.isNotEmpty && namaBaru != _nama) || p.email != _email) {
        Future.microtask(() {
          if (namaBaru.isNotEmpty) _nama = namaBaru;
          _email = p.email;
          notifyListeners();
        });
      }
      return;
    }
    _uid = uid;
    Future.microtask(() => _gantiPengguna(p));
  }

  void _setDefault() {
    _nama = '';
    _email = '';
    _telepon = '';
    _bio = '';
    _fotoBytes = null;
    _pengingatAktif = true;
    _frekuensi = FrekuensiPengingat.harian;
    _jam = const TimeOfDay(hour: 20, minute: 0);
    _notifDibaca.clear();
  }

  void _jadwalkan([bool? aktif]) => Pengingat.atur(
    aktif: aktif ?? _pengingatAktif,
    harian: _frekuensi == FrekuensiPengingat.harian,
    jam: _jam,
  );

  String _k(String uid, String nama) => 'pref_${uid}_$nama';

  Future<void> _gantiPengguna(Pengguna? p) async {
    _setDefault();
    if (p == null) {
      _jadwalkan(false); // keluar akun: hapus pengingat
      notifyListeners();
      return;
    }
    _nama = p.nama.trim();
    _email = p.email;
    notifyListeners();

    await Future.wait([
      _muatProfilFirestore(p.uid),
      _muatPreferensiLokal(p.uid),
    ]);
  }

  Future<void> _muatProfilFirestore(String uidSaatMuat) async {
    try {
      final data = await _repo.muat();
      if (data == null || _uid != uidSaatMuat) return;
      if (data.nama.isNotEmpty) _nama = data.nama;
      _telepon = data.telepon;
      _bio = data.bio;
      _fotoBytes = data.foto;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _muatPreferensiLokal(String uidSaatMuat) async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (_uid != uidSaatMuat) return;
      _pengingatAktif = sp.getBool(_k(uidSaatMuat, 'pengingat')) ?? true;
      final idx = sp.getInt(_k(uidSaatMuat, 'frekuensi')) ?? 0;
      _frekuensi = FrekuensiPengingat.values[idx.clamp(0, FrekuensiPengingat.values.length - 1)];
      final menit = (sp.getInt(_k(uidSaatMuat, 'jam')) ?? 20 * 60).clamp(0, 24 * 60 - 1);
      _jam = TimeOfDay(hour: menit ~/ 60, minute: menit % 60);
      _notifDibaca
        ..clear()
        ..addAll(sp.getStringList(_k(uidSaatMuat, 'notif_dibaca')) ?? const <String>[]);
      notifyListeners();
      _jadwalkan();
    } catch (_) {}
  }

  Future<void> _simpanLokal(Future<void> Function(SharedPreferences sp, String uid) aksi) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await aksi(await SharedPreferences.getInstance(), uid);
    } catch (_) {}
  }

  Future<String?> ubahProfil({
    required String nama,
    String? email,
    required String telepon,
    required String bio,
    Uint8List? fotoBytes,
  }) async {
    _nama = nama.trim();
    if (email != null && email.trim().isNotEmpty) _email = email.trim();
    _telepon = telepon.trim();
    _bio = bio.trim();
    if (fotoBytes != null) _fotoBytes = fotoBytes;
    notifyListeners();
    try {
      await _repo.simpan(
        ProfilData(nama: _nama, telepon: _telepon, bio: _bio, foto: _fotoBytes),
      );
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void setPengingat(bool aktif) {
    if (aktif == _pengingatAktif) return;
    _pengingatAktif = aktif;
    notifyListeners();
    _jadwalkan();
    _simpanLokal((sp, uid) => sp.setBool(_k(uid, 'pengingat'), aktif));
  }

  void setJadwal(FrekuensiPengingat frekuensi, TimeOfDay jam) {
    _frekuensi = frekuensi;
    _jam = jam;
    notifyListeners();
    _jadwalkan();
    _simpanLokal((sp, uid) async {
      await sp.setInt(_k(uid, 'frekuensi'), frekuensi.index);
      await sp.setInt(_k(uid, 'jam'), jam.hour * 60 + jam.minute);
    });
  }
}