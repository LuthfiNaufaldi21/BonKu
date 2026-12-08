import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../utils/format.dart';
import '../utils/wrapped_jadwal.dart';

class Pengingat {
  Pengingat._();

  static final _p = FlutterLocalNotificationsPlugin();
  static bool _siap = false;
  static bool _izinOk = false;
  static Future<bool>? _izinProses;

  static const _idWrapped = 100;
  static const _idLainLain = 200;
  static const jamLainLain = TimeOfDay(hour: 12, minute: 30);

  static const _saluranPengingat = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat',
      'Pengingat BonKu',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
  static const _saluranWrapped = NotificationDetails(
    android: AndroidNotificationDetails(
      'wrapped',
      'Monthly Wrapped',
      channelDescription: 'Pemberitahuan saat Monthly Wrapped bulanan siap dibuka',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
  static const _saluranKategori = NotificationDetails(
    android: AndroidNotificationDetails(
      'kategori',
      'Rapikan Kategori',
      channelDescription: 'Pengingat harian untuk merapikan resi di kategori Lain-lain',
    ),
  );

  static Future<void> _init() async {
    if (_siap) return;
    await _p.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _siap = true;
  }

  /// Izin notifikasi; permintaan yang berjalan dipakai bersama agar tidak dobel.
  static Future<bool> _izin() async {
    if (_izinOk) return true;
    final proses = _izinProses ??= _mintaIzin().whenComplete(() => _izinProses = null);
    final ok = await proses;
    if (ok) _izinOk = true;
    return ok;
  }

  static Future<bool> _mintaIzin() async {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a == null) return false;
    if (await a.areNotificationsEnabled() ?? false) return true;
    return await a.requestNotificationsPermission() ?? false;
  }

  static Future<void> _jadwal(
      int id,
      DateTime waktu,
      String judul,
      String isi,
      NotificationDetails saluran, [
        DateTimeComponents? ulang,
      ]) =>
      _p.zonedSchedule(
        id: id,
        title: judul,
        body: isi,
        scheduledDate: tz.TZDateTime.from(waktu, tz.UTC),
        notificationDetails: saluran,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: ulang,
      );

  /// Pengingat pilihan pengguna (FR-06). Hanya menyentuh ID 0-12.
  static Future<void> atur({
    required bool aktif,
    required bool harian,
    required TimeOfDay jam,
  }) async {
    try {
      await _init();
      for (var i = 0; i <= 12; i++) {
        await _p.cancel(id: i);
      }
      if (!aktif || !await _izin()) return;
      final now = DateTime.now();
      if (harian) {
        var t = DateTime(now.year, now.month, now.day, jam.hour, jam.minute);
        if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
        await _jadwal(0, t, 'BonKu', 'Sudah catat pengeluaran hari ini?', _saluranPengingat,
            DateTimeComponents.time);
      } else {
        for (var i = 0; i < 12; i++) {
          final t = DateTime(now.year, now.month + i + 1, 0, jam.hour, jam.minute);
          if (t.isAfter(now)) {
            await _jadwal(i + 1, t, 'BonKu', 'Akhir bulan! Lihat rekap bulananmu.', _saluranPengingat);
          }
        }
      }
    } catch (_) {}
  }

  /// Notifikasi "Wrapped siap" untuk 12 bulan ke depan (hari terakhir, 19.00).
  static Future<void> jadwalkanWrapped() async {
    try {
      await _init();
      for (var i = 0; i < 12; i++) {
        await _p.cancel(id: _idWrapped + i);
      }
      if (!await _izin()) return;
      final now = DateTime.now();
      for (var i = 0; i < 12; i++) {
        final bulan = DateTime(now.year, now.month + i);
        final waktu = WrappedJadwal.waktuBuka(bulan);
        if (!waktu.isAfter(now)) continue;
        await _jadwal(
          _idWrapped + i,
          waktu,
          'Monthly Wrapped siap! 🎉',
          'Lihat ke mana uangmu pergi di ${Format.bulanTahun(bulan)}. Ketuk untuk membukanya.',
          _saluranWrapped,
        );
      }
    } catch (_) {}
  }

  /// Pengingat harian merapikan resi di Lain-lain. [jumlah] 0 = batalkan.
  static Future<void> aturLainLain(int jumlah) async {
    try {
      await _init();
      await _p.cancel(id: _idLainLain);
      if (jumlah <= 0 || !await _izin()) return;
      final now = DateTime.now();
      var t = DateTime(now.year, now.month, now.day, jamLainLain.hour, jamLainLain.minute);
      if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
      await _jadwal(
        _idLainLain,
        t,
        'Rapikan kategori resimu',
        '$jumlah resi masih di kategori Lain-lain. Pilih kategori yang tepat supaya statistikmu akurat.',
        _saluranKategori,
        DateTimeComponents.time,
      );
    } catch (_) {}
  }

  /// Dipanggil saat keluar akun atau hapus akun.
  static Future<void> batalkanOtomatis() async {
    try {
      await _init();
      for (var i = 0; i < 12; i++) {
        await _p.cancel(id: _idWrapped + i);
      }
      await _p.cancel(id: _idLainLain);
    } catch (_) {}
  }

  /// Mode Demo: kirim contoh kedua notifikasi otomatis sekarang juga.
  static Future<bool> uji() async {
    try {
      await _init();
      if (!await _izin()) return false;
      await _p.show(
        id: 900,
        title: 'Monthly Wrapped siap! 🎉',
        body: 'Lihat ke mana uangmu pergi di ${Format.bulanTahun(DateTime.now())}. Ketuk untuk membukanya.',
        notificationDetails: _saluranWrapped,
      );
      await _p.show(
        id: 901,
        title: 'Rapikan kategori resimu',
        body: 'Contoh: 3 resi masih di kategori Lain-lain. Pilih kategori yang tepat supaya statistikmu akurat.',
        notificationDetails: _saluranKategori,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}