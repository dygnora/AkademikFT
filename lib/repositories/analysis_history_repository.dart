import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_history_record.dart';

const _kHistoryKey = 'akademikft_analysis_history_v1';

/// Local-first storage for Tsukamoto analysis history during early development.
///
/// Designed behind a clean interface so it can later be migrated to
/// `public.tsukamoto_analyses` with Supabase RLS.
class AnalysisHistoryNotifier extends Notifier<List<AnalysisHistoryRecord>> {
  @override
  List<AnalysisHistoryRecord> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHistoryKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .map((e) => AnalysisHistoryRecord.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.analyzedAt.compareTo(a.analyzedAt));
      state = items;
    } catch (_) {
      // Ignore corrupted local cache safely.
    }
  }

  Future<void> saveRecord(AnalysisHistoryRecord record) async {
    final next = [record, ...state];
    state = next;
    await _persist(next);
  }

  Future<void> clearAll() async {
    state = const [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistoryKey);
  }

  Future<void> _persist(List<AnalysisHistoryRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_kHistoryKey, encoded);
  }
}

final analysisHistoryProvider =
    NotifierProvider<AnalysisHistoryNotifier, List<AnalysisHistoryRecord>>(
  AnalysisHistoryNotifier.new,
);
