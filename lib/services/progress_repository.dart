import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'habit_service.dart' show dateKeyFromDate;
import 'progress_service.dart' show ProgressMap;

/// Storage for the by-date progress map (data-model-v2):
///   { "yyyy-MM-dd": { habitId: count } }
/// Reads AND writes go only through here — there is no per-habit counter and no
/// reset. ЕТАП 1 is this local SharedPreferences implementation; ЕТАП 2 swaps in
/// a Firestore-backed one behind the same [ProgressRepository] interface.
abstract class ProgressRepository {
  /// The whole map (cached after the first read).
  Future<ProgressMap> load();

  /// Check-ins for [habitId] on the local day [date] (0 if none).
  Future<int> countOn(String habitId, DateTime date);

  /// Sets the absolute count for [habitId] on [date]. 0 or less removes the
  /// entry (and the day, when it becomes empty) so the map stays compact.
  Future<void> setCount(String habitId, DateTime date, int count);

  /// Adds [delta] (a check-in = +1, an undo = -1), clamped at 0.
  Future<void> add(String habitId, DateTime date, int delta);
}

class LocalProgressRepository implements ProgressRepository {
  LocalProgressRepository._();
  static final LocalProgressRepository instance = LocalProgressRepository._();

  static const String kPrefsProgress = 'progress_map_v2';

  /// ЕТАП 2: a SEPARATE buffer of the check-in DELTAS applied while the cloud
  /// repo is not yet bound (the first seconds after launch, or a whole offline
  /// session before the anonymous sign-in lands). On bind, SyncController flushes
  /// this into Firestore with `FieldValue.increment` and clears it, so a pre-bind
  /// check-in is never dropped — distinct from [kPrefsProgress], which is the
  /// display cache and gets overwritten by the cloud copy on bind.
  static const String kPrefsPending = 'progress_pending_v2';

  /// While true, every applied delta is also recorded in the pending buffer.
  /// SyncController sets it false once the cloud repo is bound (writes then go
  /// straight to Firestore), and back true on sign-out / unbind.
  bool bufferPending = true;

  ProgressMap? _cache;

  /// Clears the in-memory cache so the next [load] re-reads prefs — used after a
  /// migration or a backup import rewrites the stored map, and by tests.
  void resetCache() => _cache = null;

  @override
  Future<ProgressMap> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    _cache = decode(prefs.getString(kPrefsProgress));
    return _cache!;
  }

  /// Parses the stored JSON into a typed map, dropping 0 / malformed entries.
  /// Pure (no I/O) so migration + tests can use it directly.
  @visibleForTesting
  static ProgressMap decode(String? s) {
    if (s == null || s.isEmpty) return <String, Map<String, int>>{};
    try {
      final raw = jsonDecode(s) as Map<String, dynamic>;
      final out = <String, Map<String, int>>{};
      raw.forEach((day, v) {
        if (v is! Map) return;
        final inner = <String, int>{};
        Map<String, dynamic>.from(v).forEach((id, c) {
          final n = c is num ? c.toInt() : 0;
          if (n != 0) inner[id] = n;
        });
        if (inner.isNotEmpty) out[day] = inner;
      });
      return out;
    } catch (_) {
      return <String, Map<String, int>>{};
    }
  }

  static String encode(ProgressMap map) => jsonEncode(map);

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefsProgress, encode(_cache ?? const {}));
  }

  @override
  Future<int> countOn(String habitId, DateTime date) async {
    final m = await load();
    return m[dateKeyFromDate(date)]?[habitId] ?? 0;
  }

  @override
  Future<void> setCount(String habitId, DateTime date, int count) async {
    final m = await load();
    final k = dateKeyFromDate(date);
    final day = m.putIfAbsent(k, () => <String, int>{});
    if (count <= 0) {
      day.remove(habitId);
    } else {
      day[habitId] = count;
    }
    if (day.isEmpty) m.remove(k);
    await _persist();
  }

  @override
  Future<void> add(String habitId, DateTime date, int delta) async {
    final current = await countOn(habitId, date);
    final target = (current + delta) < 0 ? 0 : current + delta;
    await setCount(habitId, date, target);
    // Record the ACTUAL applied delta (post-clamp) so an undo at 0 records nothing.
    if (bufferPending) await _recordPending(habitId, date, target - current);
  }

  /// Replaces the whole map (used by the one-time migration in ЕТАП 1 step 5).
  Future<void> replaceAll(ProgressMap map) async {
    _cache = map;
    await _persist();
  }

  // ── pending pre-bind buffer ──────────────────────────────────────────────
  Future<void> _recordPending(String habitId, DateTime date, int delta) async {
    if (delta == 0) return;
    final prefs = await SharedPreferences.getInstance();
    final buf = decode(prefs.getString(kPrefsPending));
    final k = dateKeyFromDate(date);
    final day = buf.putIfAbsent(k, () => <String, int>{});
    final next = (day[habitId] ?? 0) + delta;
    if (next == 0) {
      day.remove(habitId);
    } else {
      day[habitId] = next;
    }
    if (day.isEmpty) buf.remove(k);
    await prefs.setString(kPrefsPending, encode(buf));
  }

  /// The deltas accrued while unbound (`{ yyyy-MM-dd: { habitId: delta } }`).
  Future<ProgressMap> readPending() async {
    final prefs = await SharedPreferences.getInstance();
    return decode(prefs.getString(kPrefsPending));
  }

  /// Drops the pending buffer — called right after a successful flush so a second
  /// bind can never re-apply the same increments (idempotency).
  Future<void> clearPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kPrefsPending);
  }
}
