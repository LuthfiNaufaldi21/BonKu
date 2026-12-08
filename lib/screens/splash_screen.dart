import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'auth_screen.dart';
import 'main_nav_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _ukuranLogo = 138.0; // sama dengan logo splash Android
  static const _teal = Color(0xFF00897B);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addStatusListener((s) {
    if (s == AnimationStatus.completed) _lanjut();
  });

  late final Animation<double> _halo = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
  );
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.10, 0.55, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _slogan = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.50, 0.78, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (!mounted) return;
    final masuk = context.read<AuthProvider>().pengguna != null;
    final tujuan = masuk ? const MainNavScreen() : const AuthScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondary) => tujuan,
        transitionsBuilder: (context, animation, secondary, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  /// Topeng gradien yang menyapu dari kiri ke kanan dengan tepi lembut.
  Shader _sapu(Rect rect) {
    const tepi = 0.2;
    final t = _reveal.value;
    final solid = (t * (1 + tepi) - tepi).clamp(0.0, 1.0);
    final pudar = (t * (1 + tepi)).clamp(0.0, 1.0);
    return LinearGradient(
      colors: const [Colors.white, Colors.white, Colors.transparent, Colors.transparent],
      stops: [0.0, solid, pudar, 1.0],
    ).createShader(rect);
  }

  @override
  Widget build(BuildContext context) {
    // Mode sistem (bukan mode aplikasi) agar selalu sama dengan splash Android.
    final gelap = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final latar = gelap ? const Color(0xFF0E1116) : const Color(0xFFF6FAF9);
    final warnaJudul = gelap ? Colors.white : const Color(0xFF00695C);
    final warnaSlogan = gelap ? Colors.white60 : const Color(0xFF5B7A75);
    final gayaSistem = (gelap ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: latar,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: gayaSistem,
      child: Scaffold(
        backgroundColor: latar,
        // Scaffold memberi body batasan longgar; tanpa SizedBox.expand, Stack
        // hanya sebesar cahaya (340x340) dan menempel di kiri atas layar.
        body: SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Cahaya lembut di belakang logo (menyala pelan, tidak ada di splash Android).
              FadeTransition(
                opacity: _halo,
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _teal.withValues(alpha: gelap ? 0.30 : 0.18),
                        _teal.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              // Bayangan logo, juga menyala pelan.
              FadeTransition(
                opacity: _halo,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_ukuranLogo * 0.22),
                    boxShadow: [
                      BoxShadow(
                        color: _teal.withValues(alpha: gelap ? 0.35 : 0.28),
                        blurRadius: 36,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: const SizedBox(width: _ukuranLogo, height: _ukuranLogo),
                ),
              ),
              Image.asset('assets/logo/logo.png', width: _ukuranLogo, height: _ukuranLogo),
              Transform.translate(
                offset: const Offset(0, _ukuranLogo / 2 + 34),
                child: AnimatedBuilder(
                  animation: _reveal,
                  builder: (context, child) => ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: _sapu,
                    child: child,
                  ),
                  child: Text(
                    'BonKu',
                    style: TextStyle(
                      color: warnaJudul,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _slogan,
                builder: (context, child) => Opacity(
                  opacity: _slogan.value,
                  child: Transform.translate(
                    offset: Offset(0, _ukuranLogo / 2 + 72 + (1 - _slogan.value) * 8),
                    child: child,
                  ),
                ),
                child: Text(
                  'Catat pengeluaran, tanpa ribet',
                  style: TextStyle(
                    color: warnaSlogan,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}