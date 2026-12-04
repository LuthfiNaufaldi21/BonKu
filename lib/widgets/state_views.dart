import 'dart:math' as math;

import 'package:flutter/material.dart';

class LoadingView extends StatelessWidget {
  final String pesan;

  const LoadingView({super.key, this.pesan = 'Memuat data...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            pesan,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String pesan;
  final String? labelAksi;
  final VoidCallback? onAksi;

  /// Jika diisi, layar bisa ditarik ke bawah untuk memuat ulang.
  final Future<void> Function()? onRefresh;

  const EmptyView({
    super.key,
    required this.icon,
    required this.judul,
    required this.pesan,
    this.labelAksi,
    this.onAksi,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isi = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 56, color: cs.onSurfaceVariant.withValues(alpha: 0.6)),
        const SizedBox(height: 16),
        Text(
          judul,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          pesan,
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
        if (labelAksi != null && onAksi != null) ...[
          const SizedBox(height: 20),
          FilledButton(onPressed: onAksi, child: Text(labelAksi!)),
        ],
      ],
    );

    if (onRefresh == null) {
      return Center(
        child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: isi),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh!,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: c.maxHeight.isFinite ? math.max(0.0, c.maxHeight - 64) : 0.0,
            ),
            child: Center(child: isi),
          ),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String pesan;
  final VoidCallback onRetry;

  /// Izinkan tarik ke bawah untuk memuat ulang (matikan jika induknya sudah
  /// punya RefreshIndicator sendiri).
  final bool tarikUntukMuat;

  const ErrorView({
    super.key,
    required this.pesan,
    required this.onRetry,
    this.tarikUntukMuat = true,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.cloud_off_rounded,
      judul: 'Gagal memuat data',
      pesan: pesan,
      labelAksi: 'Coba lagi',
      onAksi: onRetry,
      onRefresh: tarikUntukMuat
          ? () async {
        final hasil = Function.apply(onRetry, const []);
        if (hasil is Future) await hasil;
      }
          : null,
    );
  }
}

/// Banner tipis saat daftar berasal dari salinan offline.
class BannerOffline extends StatelessWidget {
  const BannerOffline({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: cs.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tidak ada koneksi. Menampilkan data tersimpan terakhir. Tarik ke bawah untuk memuat ulang.',
              style: TextStyle(fontSize: 12, color: cs.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}