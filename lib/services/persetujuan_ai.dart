import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persetujuan sekali di awal sebelum foto struk dikirim ke layanan AI Google.
class PersetujuanAi {
  PersetujuanAi._();

  static const _kunci = 'setuju_pemindaian_ai';

  static Future<bool> minta(BuildContext context) async {
    final sp = await SharedPreferences.getInstance();
    if (sp.getBool(_kunci) ?? false) return true;
    if (!context.mounted) return false;

    final setuju = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Izin pembacaan struk oleh AI'),
        content: const Text(
          'Untuk membaca struk, foto yang kamu pilih dikirim sementara ke layanan AI Google '
              '(Gemini) lewat Firebase. BonKu sendiri tidak menyimpan foto itu di database; '
              'pemrosesan di sisi Google mengikuti kebijakan Google.\n\n'
              'Hindari memotret informasi sensitif seperti nomor kartu atau PIN. '
              'Kamu juga bisa mencatat tanpa AI lewat Input Manual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak, terima kasih'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Setuju dan lanjut'),
          ),
        ],
      ),
    );
    if (setuju == true) await sp.setBool(_kunci, true);
    return setuju == true;
  }
}