import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One saved analysis: the CV text plus the headline result, so the Saved
/// tab can list it without re-reading the whole CV.
class SavedAnalysis {
  const SavedAnalysis({
    required this.id,
    required this.title,
    required this.text,
    required this.score,
    required this.bestRole,
    required this.analyzedAt,
  });

  final String id;
  final String title;
  final String text;
  final int score;
  final String bestRole;
  final DateTime analyzedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'score': score,
        'bestRole': bestRole,
        'analyzedAt': analyzedAt.toIso8601String(),
      };

  factory SavedAnalysis.fromJson(Map<String, dynamic> json) {
    return SavedAnalysis(
      id: json['id'] as String,
      title: json['title'] as String,
      text: json['text'] as String,
      score: json['score'] as int,
      bestRole: json['bestRole'] as String,
      analyzedAt: DateTime.parse(json['analyzedAt'] as String),
    );
  }
}

/// Persists saved analyses on the device (SharedPreferences, key
/// `saved_analyses_v1`). Nothing is uploaded anywhere.
class SavedAnalysesRepository {
  static const String _key = 'saved_analyses_v1';

  Future<List<SavedAnalysis>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedAnalysis.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(SavedAnalysis analysis) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadAll();
    current.removeWhere((a) => a.id == analysis.id);
    current.insert(0, analysis);
    await prefs.setString(
      _key,
      jsonEncode(current.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadAll();
    current.removeWhere((a) => a.id == id);
    await prefs.setString(
      _key,
      jsonEncode(current.map((a) => a.toJson()).toList()),
    );
  }
}
