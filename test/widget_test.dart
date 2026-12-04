import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bonku_app/main.dart';
import 'package:bonku_app/providers/theme_provider.dart';

void main() {
  testWidgets('BonKuApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: const BonKuApp(),
      ),
    );

    // Splash Screen menampilkan nama dan logo aplikasi.
    expect(find.text('BonKu'), findsWidgets);
    expect(find.byType(Image), findsOneWidget);
  });
}