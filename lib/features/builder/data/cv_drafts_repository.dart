import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/cv_draft.dart';

/// Local database for CV drafts (SharedPreferences JSON).
///
/// This is the app's database decision, stated plainly: drafts are stored
/// only on this device. There is no cloud API or cloud database, because
/// CVs are private and a cloud store would need accounts, uploads and a
/// server — breaking the free, offline promise. The trade-off is honest
/// too: clearing browser/site data deletes drafts, so export the PDF/TXT
/// for anything you must keep.
class CvDraftsRepository {
  static const String _draftsKey = 'cv_drafts_v1';
  static const String _autosaveKey = 'cv_builder_autosave_v1';

  Future<List<CvDraft>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final drafts = list
          .map((e) => CvDraft.fromJson(e as Map<String, dynamic>))
          .toList();
      drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return drafts;
    } catch (_) {
      return [];
    }
  }

  Future<void> save(CvDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadAll();
    current.removeWhere((d) => d.id == draft.id);
    current.insert(0, draft.copyWith(updatedAt: DateTime.now()));
    await prefs.setString(
      _draftsKey,
      jsonEncode(current.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadAll();
    current.removeWhere((d) => d.id == id);
    await prefs.setString(
      _draftsKey,
      jsonEncode(current.map((d) => d.toJson()).toList()),
    );
  }

  /// Autosave of the draft currently open in the builder, so leaving the
  /// tab or refreshing the page does not lose work.
  Future<void> saveAutosave(CvDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_autosaveKey, jsonEncode(draft.toJson()));
  }

  Future<CvDraft?> loadAutosave() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_autosaveKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return CvDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAutosave() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_autosaveKey);
  }
}
