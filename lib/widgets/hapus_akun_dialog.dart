import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// Dialog konfirmasi hapus akun. Mengembalikan true jika akun berhasil dihapus.
Future<bool> tampilkanHapusAkun(BuildContext context) async {
  final hasil = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _HapusAkunDialog(),
  );
  return hasil ?? false;
}

class _HapusAkunDialog extends StatefulWidget {
  const _HapusAkunDialog();

  @override
  State<_HapusAkunDialog> createState() => _HapusAkunDialogState();
}

class _HapusAkunDialogState extends State<_HapusAkunDialog> {
  final _sandi = TextEditingController();
  bool _proses = false;
  bool _lihat = false;
  String? _galat;

  @override
  void dispose() {
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _hapus() async {
    if (_sandi.text.isEmpty) {
      setState(() => _galat = 'Masukkan kata sandi untuk konfirmasi.');
      return;
    }
    setState(() {
      _proses = true;
      _galat = null;
    });
    final auth = context.read<AuthProvider>();
    final ok = await auth.hapusAkun(_sandi.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _proses = false;
        _galat = auth.errorMessage ?? 'Gagal menghapus akun. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Hapus akun permanen?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Semua resi, kategori, dan profilmu akan dihapus dari server dan tidak bisa '
                'dikembalikan. Masukkan kata sandi untuk melanjutkan.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _sandi,
            obscureText: !_lihat,
            enabled: !_proses,
            decoration: InputDecoration(
              labelText: 'Kata sandi',
              border: const OutlineInputBorder(),
              errorText: _galat,
              suffixIcon: IconButton(
                tooltip: _lihat ? 'Sembunyikan' : 'Tampilkan',
                onPressed: () => setState(() => _lihat = !_lihat),
                icon: Icon(_lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              ),
            ),
            onSubmitted: (_) => _proses ? null : _hapus(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _proses ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError),
          onPressed: _proses ? null : _hapus,
          child: _proses
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Hapus Permanen'),
        ),
      ],
    );
  }
}