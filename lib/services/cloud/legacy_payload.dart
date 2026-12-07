import 'dart:convert';

import '../../models/legacy_habit_data.dart';

/// Parses the OLD cloud blob — `users/{uid}.payload`, a `BackupService.exportJson`
/// string left behind by the removed blob-sync (`cloud_sync_service.dart`) — into
/// per-habit legacy data keyed by habit id.
///
/// The blob is never deleted (only a full account deletion removes the user doc),
/// so it stays available as the ONLY source of a profile user's pre-migration
/// streak baselines when those were never carried into `users/{uid}/habits/{id}`
/// (the 1.4.16 baseline bug). Shape:
///   payload (String) → { "data": { "habits": "<json array string>", ... }, ... }
/// where `data.habits` is itself the raw `kPrefsHabits` JSON string of habits in
/// the OLD format (with `streak` / `lastCompletedDate` / `goalCount` / ...).
class LegacyPayload {
  /// [payloadField] is the raw `payload` value read from the user doc (a String,
  /// or null/other when the user never used blob sync). Always returns a map —
  /// empty on anything missing or malformed, never throws.
  static Map<String, LegacyHabitData> parse(Object? payloadField) {
    if (payloadField is! String || payloadField.isEmpty) {
      return const <String, LegacyHabitData>{};
    }
    try {
      final outer = jsonDecode(payloadField);
      if (outer is! Map) return const {};
      final data = outer['data'];
      if (data is! Map) return const {};
      final habitsStr = data['habits'];
      if (habitsStr is! String) return const {};
      final list = jsonDecode(habitsStr);
      if (list is! List) return const {};
      final out = <String, LegacyHabitData>{};
      for (final e in list) {
        if (e is Map) {
          final l = LegacyHabitData.fromJson(Map<String, dynamic>.from(e));
          if (l.id.isNotEmpty) out[l.id] = l;
        }
      }
      return out;
    } catch (_) {
      return const <String, LegacyHabitData>{};
    }
  }
}
