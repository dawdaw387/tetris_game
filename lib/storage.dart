import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Локальное хранилище: прогресс по уровням и рекорд.
class Storage {
  static const _unlockedKey = 'unlocked_levels';
  static const _bestKey = 'best_score';

  static Future<int> unlockedLevels() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getInt(_unlockedKey) ?? 1).clamp(1, 3);
    } catch (_) {
      return 1;
    }
  }

  static Future<void> unlock(int count) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(_unlockedKey) ?? 1;
      await prefs.setInt(_unlockedKey, max(current, count.clamp(1, 3)));
    } catch (_) {}
  }

  static Future<int> bestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_bestKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> saveBest(int score) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (score > (prefs.getInt(_bestKey) ?? 0)) {
        await prefs.setInt(_bestKey, score);
      }
    } catch (_) {}
  }

  static Future<void> reset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_unlockedKey);
      await prefs.remove(_bestKey);
    } catch (_) {}
  }
}
