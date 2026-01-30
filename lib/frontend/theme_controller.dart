import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  ThemeMode _mode = ThemeMode.light;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString('theme') ?? 'light';
    _mode = (v == 'dark') ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setFromString(String v, {bool persist = true}) async {
    final newMode = (v == 'dark') ? ThemeMode.dark : ThemeMode.light;
    _mode = newMode;
    notifyListeners();

    if (persist) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('theme', v == 'dark' ? 'dark' : 'light');
    }
  }

  String get asString => _mode == ThemeMode.dark ? 'dark' : 'light';
}
