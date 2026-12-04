import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Pengingat sistem (FR-06), tetap muncul saat aplikasi ditutup.
class Pengingat {
  Pengingat._();
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _siap = false;

  static Future<void> atur({
    required bool aktif,
    required bool harian,
    required TimeOfDay jam,
  }) async {
    try {
      if (!_siap) {
        await _p.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
        );
        _siap = true;
      }
      await _p.cancelAll();
      if (!aktif) return;
      await _p
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      final now = DateTime.now();
      if (harian) {
        var t = DateTime(now.year, now.month, now.day, jam.hour, jam.minute);
        if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
        await _jadwal(0, t, 'Sudah catat pengeluaran hari ini?', DateTimeComponents.time);
      } else {
        for (var i = 0; i < 12; i++) {
          final t = DateTime(now.year, now.month + i + 1, 0, jam.hour, jam.minute);
          if (t.isAfter(now)) await _jadwal(i + 1, t, 'Akhir bulan! Lihat Monthly Wrapped-mu.');
        }
      }
    } catch (_) {}
  }

  static Future<void> _jadwal(int id, DateTime t, String isi, [DateTimeComponents? ulang]) =>
      _p.zonedSchedule(
        id: id,
        title: 'BonKu',
        body: isi,
        scheduledDate: tz.TZDateTime.from(t, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'pengingat',
            'Pengingat BonKu',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: ulang,
      );
}