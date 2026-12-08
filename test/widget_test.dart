import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bonku_app/main.dart';
import 'package:bonku_app/models/pengguna.dart';
import 'package:bonku_app/providers/auth_provider.dart';
import 'package:bonku_app/providers/theme_provider.dart';
import 'package:bonku_app/repositories/auth_repository.dart';

/// Repositori auth palsu: tidak ada pengguna yang masuk, tanpa Firebase.
class _AuthPalsu implements AuthRepository {
  @override
  Pengguna? get penggunaSaatIni => null;

  @override
  Stream<Pengguna?> get perubahanPengguna => const Stream.empty();

  @override
  Future<Pengguna> masuk({required String email, required String sandi}) =>
      throw UnimplementedError();

  @override
  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String sandi,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> ubahNama(String nama) async {}

  @override
  Future<void> keluar() async {}

  @override
  Future<void> kirimResetSandi(String email) async {}

  @override
  Future<void> hapusAkun({required String sandi}) async {}
}

void main() {
  testWidgets('BonKuApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider(_AuthPalsu())),
        ],
        child: const BonKuApp(),
      ),
    );

    // Splash hanya menampilkan logo (nama aplikasi ada di splash sistem Android).
    expect(find.byType(Image), findsOneWidget);
  });
}