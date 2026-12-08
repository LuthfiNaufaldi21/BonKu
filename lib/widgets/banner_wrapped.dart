import 'package:flutter/material.dart';

import '../screens/monthly_wrapped_screen.dart';
import '../utils/format.dart';

class BannerWrapped extends StatelessWidget {
  final DateTime bulan;

  const BannerWrapped({super.key, required this.bulan});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hsl = HSLColor.fromColor(cs.primary);
    final akhir = hsl.withLightness((hsl.lightness - 0.12).clamp(0.0, 1.0)).toColor();
    final teks = cs.onPrimary;

    Widget bulat(double ukuran, double alpha) => Container(
      height: ukuran,
      width: ukuran,
      decoration: BoxDecoration(shape: BoxShape.circle, color: teks.withValues(alpha: alpha)),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cs.primary, akhir],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MonthlyWrappedScreen(bulan: bulan)),
          ),
          child: Stack(
            children: [
              Positioned(top: -40, right: -30, child: bulat(150, 0.10)),
              Positioned(bottom: -50, right: 70, child: bulat(110, 0.07)),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: teks.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_rounded, size: 14, color: teks),
                          const SizedBox(width: 6),
                          Text(
                            'TERSEDIA SEKARANG',
                            style: TextStyle(
                              color: teks,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Monthly Wrapped ${Format.bulanTahun(bulan)}',
                      style: TextStyle(color: teks, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Intip ke mana saja uangmu pergi bulan ini.',
                      style: TextStyle(color: teks.withValues(alpha: 0.85), fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: teks,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Buka Wrapped',
                            style: TextStyle(
                              color: cs.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 16, color: cs.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}