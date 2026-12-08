import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeProvider({bool? awalGelap})
      : _isDarkMode =
      awalGelap ?? PlatformDispatcher.instance.platformBrightness == Brightness.dark;

  bool _isDarkMode;

  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  // Mengubah status tema dan menyimpannya ke memori HP
  void toggleTheme(bool isOn) async {
    _isDarkMode = isOn;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isOn);
  }
}