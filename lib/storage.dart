import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class Storage {
  static const String _key = 'srs_decks';

  static Future<List<Deck>> loadDecks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final content = prefs.getString(_key);
      if (content == null || content.trim().isEmpty) {
        debugPrint('SRS Storage: данных нет, начинаем с пустого списка');
        return [];
      }
      final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
      final decks = jsonList
          .map((e) => Deck.fromJson(e as Map<String, dynamic>))
          .toList();
      debugPrint('SRS Storage: загружено ${decks.length} колод');
      return decks;
    } catch (e, st) {
      debugPrint('SRS Storage: ОШИБКА загрузки: $e\n$st');
      return [];
    }
  }

  static Future<void> saveDecks(List<Deck> decks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = decks.map((d) => d.toJson()).toList();
      final encoded = jsonEncode(jsonList);
      final success = await prefs.setString(_key, encoded);
      if (!success) {
        throw Exception('SharedPreferences вернул false при записи');
      }
      debugPrint('SRS Storage: сохранено ${decks.length} колод (${encoded.length} байт)');
    } catch (e, st) {
      debugPrint('SRS Storage: ОШИБКА сохранения: $e\n$st');
      rethrow;
    }
  }
}